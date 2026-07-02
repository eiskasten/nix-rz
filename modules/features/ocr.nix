{
  perSystem =
    { pkgs, self', ... }:
    {
      packages.ocr-screenshot = pkgs.writeShellApplication {
        name = "ocr-screenshot";

        runtimeInputs = with pkgs; [
          grim
          slurp
          tesseract
          wl-clipboard
          imagemagick
          libnotify
        ];

        text = ''
          tmp="$(mktemp --suffix=.png)"
          trap 'rm -f "$tmp"' EXIT

          grim -g "$(slurp)" "$tmp"

          text="$(
            magick "$tmp" \
              -colorspace Gray \
              -resize 200% \
              -sharpen 0x1 \
              png:- |
            tesseract stdin stdout -l eng 2>/dev/null
          )"

          if [ -n "$text" ]; then
            printf '%s' "$text" | wl-copy
            notify-send "OCR" "Text copied to clipboard"
          else
            notify-send "OCR" "No text detected"
          fi
        '';
      };

      apps.ocr-screenshot = {
        type = "app";
        program = pkgs.lib.getExe self'.packages.ocr-screenshot;
      };

      apps.default = self'.apps.ocr-screenshot;
    };
}
