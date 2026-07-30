/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2024 Juan Pablo Lozano <libredeb@gmail.com>
 */

namespace Vinyl.Widgets {
    public class Track : GLib.Object {
        public Vinyl.Library.Track track { get; private set; }
        private SDL.Video.Texture? album_art_texture;
        private static SDL.Video.Texture? favorites_on_texture = null;
        private static SDL.Video.Texture? default_cover_texture = null;
        public SDL.Video.Rect rect;
        public bool focused = false;
        private bool texture_loaded = false;

        public Track (SDL.Video.Renderer renderer, Vinyl.Library.Track track, int x, int y, int w, int h) {
            this.track = track;
            this.rect = { x, y, w, h };
        }

        public void refresh_cover (string new_path) {
            track.album_art_path = new_path;
            album_art_texture = null;
            texture_loaded = false;
        }

        private void ensure_textures (SDL.Video.Renderer renderer) {
            if (texture_loaded) return;
            texture_loaded = true;

            if (track.album_art_path != null) {
                var surface = SDLImage.load (track.album_art_path);
                if (surface != null) {
                    this.album_art_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
                }
            }

            if (default_cover_texture == null) {
                var def_surface = SDLImage.load (Constants.DEFAULT_COVER_ICON_PATH);
                if (def_surface != null) {
                    default_cover_texture = SDL.Video.Texture.create_from_surface (renderer, def_surface);
                }
            }

            if (favorites_on_texture == null) {
                favorites_on_texture = SDLImage.load_texture (renderer, Constants.FAVORITES_ON_ICON_PATH);
            }
        }

        public void render (SDL.Video.Renderer renderer, SDLTTF.Font font, SDLTTF.Font small_font) {
            ensure_textures (renderer);

            if (focused) {
                renderer.set_draw_color (75, 45, 32, 255); // Highlight color #4b2d20
            } else {
                renderer.set_draw_color (20, 20, 25, 255); // Default background color
            }
            renderer.fill_rect (this.rect);

            // Render album art
            var art_size = (int)(this.rect.h * 0.8);
            var art_dest_rect = SDL.Video.Rect () {
                x = this.rect.x + 20,
                y = (int)(this.rect.y + (this.rect.h / 2) - (art_size / 2)),
                w = art_size,
                h = art_size
            };
            unowned SDL.Video.Texture? art = album_art_texture ?? default_cover_texture;
            if (art != null) {
                renderer.copy (art, null, art_dest_rect);
            }

            int fav_area = this.track.favorite ? 45 + 10 : 0;
            int text_x = (int)(art_dest_rect.x + art_dest_rect.w + 20);
            int max_text_w = this.rect.x + (int) this.rect.w - text_x - 20 - fav_area;

            render_ellipsized (renderer, font, this.track.title, {255, 255, 255, 255},
                text_x, (int)(this.rect.y + (this.rect.h / 2)), max_text_w, true);

            render_ellipsized (renderer, small_font, this.track.artist, {200, 200, 200, 255},
                text_x, (int)(this.rect.y + (this.rect.h / 2)), max_text_w, false);

            if (this.track.favorite && favorites_on_texture != null) {
                int fav_w = 45;
                int fav_h = 34;
                int fav_x = this.rect.x + (int) this.rect.w - fav_w - 15;
                int fav_y = (int)(this.rect.y + (this.rect.h - fav_h) / 2);
                renderer.copy (favorites_on_texture, null, {fav_x, fav_y, fav_w, fav_h});
            }
        }

        private void render_ellipsized (
            SDL.Video.Renderer renderer,
            SDLTTF.Font font,
            string text,
            SDL.Video.Color color,
            int x, int y,
            int max_width,
            bool above_baseline
        ) {
            string display_text = text;
            var surface = font.render (display_text, color);
            var texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            int tw, th;
            texture.query (null, null, out tw, out th);

            if (tw > max_width) {
                string truncated = text;
                while (truncated.length > 1) {
                    truncated = truncated.substring (0, truncated.length - 1);
                    display_text = truncated + "…";
                    surface = font.render (display_text, color);
                    texture = SDL.Video.Texture.create_from_surface (renderer, surface);
                    texture.query (null, null, out tw, out th);
                    if (tw <= max_width) {
                        break;
                    }
                }
            }

            int dest_y = above_baseline ? y - th : y;
            renderer.copy (texture, null, {x, dest_y, tw, th});
        }
    }
}
