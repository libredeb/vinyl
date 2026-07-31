namespace Vinyl.Utils {
    public class Drawing {

        /**
         * Loads an image and scales it down to fit within max_size×max_size.
         * If the image is already smaller, it is returned as-is.
         * Returns null on failure.
         */
        public static SDL.Video.Texture? load_texture_scaled (
            SDL.Video.Renderer renderer,
            string path,
            int max_size
        ) {
            var surface = SDLImage.load (path);
            if (surface == null) return null;

            int sw = surface.w;
            int sh = surface.h;
            if (sw <= max_size && sh <= max_size) {
                return SDL.Video.Texture.create_from_surface (renderer, surface);
            }

            int dw, dh;
            if (sw >= sh) {
                dw = max_size;
                dh = (int)((double) sh / sw * max_size);
                if (dh < 1) dh = 1;
            } else {
                dh = max_size;
                dw = (int)((double) sw / sh * max_size);
                if (dw < 1) dw = 1;
            }

            var scaled = new SDL.Video.Surface.rgb_with_format (
                dw, dh, 32, SDL.Video.PixelRAWFormat.RGBA8888
            );
            if (scaled == null) {
                return SDL.Video.Texture.create_from_surface (renderer, surface);
            }

            var dst_rect = SDL.Video.Rect () { x = 0, y = 0, w = dw, h = dh };
            surface.blit_scaled (null, scaled, dst_rect);
            return SDL.Video.Texture.create_from_surface (renderer, scaled);
        }

        private static void draw_filled_circle (SDL.Video.Renderer renderer, int x, int y, int radius) {
            for (int dy = -radius; dy <= radius; dy++) {
                int dx = (int) GLib.Math.round (GLib.Math.sqrt (radius * radius - dy * dy));
                renderer.draw_line (x - dx, y + dy, x + dx, y + dy);
            }
        }

        public static void draw_rounded_rect (SDL.Video.Renderer renderer, SDL.Video.Rect rect) {
            int radius = (int) rect.h / 2;

            if (rect.w < rect.h) {
                draw_filled_circle (renderer, (int) rect.x + (int) rect.w / 2, (int) rect.y + radius, (int) rect.w / 2);
            } else {
                var fill_r = SDL.Video.Rect () {
                    x = (int) rect.x + radius,
                    y = rect.y,
                    w = (int) rect.w - (2 * radius),
                    h = rect.h
                };
                renderer.fill_rect (fill_r);
                draw_filled_circle (renderer, (int) rect.x + radius, (int) rect.y + radius, radius);
                draw_filled_circle (renderer, (int) rect.x + (int) rect.w - radius, (int) rect.y + radius, radius);
            }
        }

        public static void draw_rounded_rect_r (SDL.Video.Renderer renderer, SDL.Video.Rect rect, int radius) {
            if (radius <= 0) {
                renderer.fill_rect (rect);
                return;
            }
            int r = radius;
            if (r > (int) rect.h / 2) r = (int) rect.h / 2;
            if (r > (int) rect.w / 2) r = (int) rect.w / 2;

            var center = SDL.Video.Rect () {
                x = rect.x, y = (int) rect.y + r,
                w = rect.w, h = (int) rect.h - 2 * r
            };
            renderer.fill_rect (center);

            var top = SDL.Video.Rect () {
                x = (int) rect.x + r, y = rect.y,
                w = (int) rect.w - 2 * r, h = r
            };
            renderer.fill_rect (top);

            var bottom = SDL.Video.Rect () {
                x = (int) rect.x + r, y = (int) rect.y + (int) rect.h - r,
                w = (int) rect.w - 2 * r, h = r
            };
            renderer.fill_rect (bottom);

            draw_filled_circle (renderer, (int) rect.x + r, (int) rect.y + r, r);
            draw_filled_circle (renderer, (int) rect.x + (int) rect.w - 1 - r, (int) rect.y + r, r);
            draw_filled_circle (renderer, (int) rect.x + r, (int) rect.y + (int) rect.h - 1 - r, r);
            draw_filled_circle (renderer, (int) rect.x + (int) rect.w - 1 - r, (int) rect.y + (int) rect.h - 1 - r, r);
        }
    }
}
