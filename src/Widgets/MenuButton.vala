/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2024 Juan Pablo Lozano <libredeb@gmail.com>
 */

namespace Vinyl.Widgets {
    public class MenuButton : GLib.Object {
        private SDL.Video.Texture icon_texture;
        private static SDL.Video.Texture? shared_arrow_texture = null;
        private SDL.Video.Rect button_rect;
        public string id;
        public string text;
        public bool focused = false;

        private SDL.Video.Texture? cached_text_texture = null;
        private int cached_text_w = 0;
        private int cached_text_h = 0;

        public MenuButton (
            SDL.Video.Renderer renderer,
            string icon_path,
            string id,
            string text,
            int x, int y, int w, int h
        ) throws IOError {
            this.id = id;
            this.text = text;
            this.button_rect = { x, y, w, h };

            var surface = SDLImage.load (icon_path);
            if (surface == null) {
                throw new IOError.FAILED (SDL.get_error ());
            }
            this.icon_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            if (icon_texture == null) {
                throw new IOError.FAILED (SDL.get_error ());
            }

            if (shared_arrow_texture == null) {
                var arrow_surface = SDLImage.load (Constants.ARROW_RIGHT_ICON_PATH);
                if (arrow_surface == null) {
                    throw new IOError.FAILED (SDL.get_error ());
                }
                shared_arrow_texture = SDL.Video.Texture.create_from_surface (renderer, arrow_surface);
                if (shared_arrow_texture == null) {
                    throw new IOError.FAILED (SDL.get_error ());
                }
            }
        }

        public void render (SDL.Video.Renderer renderer, SDLTTF.Font font) {
            if (focused) {
                renderer.set_draw_color (40, 40, 50, 255);
            } else {
                renderer.set_draw_color (20, 20, 25, 255);
            }
            renderer.fill_rect (this.button_rect);

            var icon_h = (int)(this.button_rect.h * 0.6);
            var icon_w = icon_h;
            var icon_dest_rect = SDL.Video.Rect () {
                x = this.button_rect.x + 40,
                y = (int)(this.button_rect.y + (this.button_rect.h / 2) - (icon_h / 2)),
                w = icon_w,
                h = icon_h
            };
            renderer.copy (this.icon_texture, null, icon_dest_rect);

            if (cached_text_texture == null) {
                var text_surface = font.render (this.text, {255, 255, 255, 255});
                if (text_surface != null) {
                    cached_text_texture = SDL.Video.Texture.create_from_surface (renderer, text_surface);
                    if (cached_text_texture != null) {
                        cached_text_texture.query (null, null, out cached_text_w, out cached_text_h);
                    }
                }
            }

            if (cached_text_texture != null) {
                var text_dest_rect = SDL.Video.Rect () {
                    x = (int)(icon_dest_rect.x + icon_dest_rect.w + 40),
                    y = (int)(this.button_rect.y + (this.button_rect.h / 2) - (cached_text_h / 2)),
                    w = cached_text_w,
                    h = cached_text_h
                };
                renderer.copy (cached_text_texture, null, text_dest_rect);
            }

            var arrow_dest_rect = SDL.Video.Rect () {
                x = (int)(this.button_rect.x + this.button_rect.w - 50 - 40),
                y = (int)(this.button_rect.y + (this.button_rect.h / 2) - (32 / 2)),
                w = 24,
                h = 32
            };
            renderer.copy (shared_arrow_texture, null, arrow_dest_rect);
        }

        public bool is_clicked (int x, int y) {
            return (x > this.button_rect.x &&
                    x < this.button_rect.x + this.button_rect.w &&
                    y > this.button_rect.y &&
                    y < this.button_rect.y + this.button_rect.h);
        }
    }
}
