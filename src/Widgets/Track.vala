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

        private SDL.Video.Texture? cached_title_texture = null;
        private SDL.Video.Texture? cached_artist_texture = null;
        private int cached_title_tw = 0;
        private int cached_title_th = 0;
        private int cached_artist_tw = 0;
        private int cached_artist_th = 0;
        private int cached_max_text_w = -1;
        private bool cached_fav_state = false;

        public Track (SDL.Video.Renderer renderer, Vinyl.Library.Track track, int x, int y, int w, int h) {
            this.track = track;
            this.rect = { x, y, w, h };
        }

        public void bind_track (Vinyl.Library.Track new_track) {
            if (this.track == new_track) return;
            bool same_art = (this.track.album_art_path == new_track.album_art_path);
            this.track = new_track;
            invalidate_text_cache ();
            if (!same_art) {
                album_art_texture = null;
                texture_loaded = false;
            }
        }

        public void refresh_cover (string new_path) {
            track.album_art_path = new_path;
            album_art_texture = null;
            texture_loaded = false;
        }

        private void invalidate_text_cache () {
            cached_title_texture = null;
            cached_artist_texture = null;
            cached_max_text_w = -1;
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
                renderer.set_draw_color (75, 45, 32, 255);
            } else {
                renderer.set_draw_color (20, 20, 25, 255);
            }
            renderer.fill_rect (this.rect);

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

            if (cached_max_text_w != max_text_w || cached_fav_state != this.track.favorite) {
                invalidate_text_cache ();
                cached_max_text_w = max_text_w;
                cached_fav_state = this.track.favorite;
            }

            ensure_title_texture (renderer, font, max_text_w);
            if (cached_title_texture != null) {
                int dest_y = (int)(this.rect.y + (this.rect.h / 2)) - cached_title_th;
                renderer.copy (cached_title_texture, null, {text_x, dest_y, cached_title_tw, cached_title_th});
            }

            ensure_artist_texture (renderer, small_font, max_text_w);
            if (cached_artist_texture != null) {
                int dest_y = (int)(this.rect.y + (this.rect.h / 2));
                renderer.copy (cached_artist_texture, null, {text_x, dest_y, cached_artist_tw, cached_artist_th});
            }

            if (this.track.favorite && favorites_on_texture != null) {
                int fav_w = 45;
                int fav_h = 34;
                int fav_x = this.rect.x + (int) this.rect.w - fav_w - 15;
                int fav_y = (int)(this.rect.y + (this.rect.h - fav_h) / 2);
                renderer.copy (favorites_on_texture, null, {fav_x, fav_y, fav_w, fav_h});
            }
        }

        private void ensure_title_texture (SDL.Video.Renderer renderer, SDLTTF.Font font, int max_width) {
            if (cached_title_texture != null) return;
            cached_title_texture = render_ellipsized_to_texture (
                renderer, font, this.track.title, {255, 255, 255, 255}, max_width,
                out cached_title_tw, out cached_title_th);
        }

        private void ensure_artist_texture (SDL.Video.Renderer renderer, SDLTTF.Font font, int max_width) {
            if (cached_artist_texture != null) return;
            cached_artist_texture = render_ellipsized_to_texture (
                renderer, font, this.track.artist, {200, 200, 200, 255}, max_width,
                out cached_artist_tw, out cached_artist_th);
        }

        private static SDL.Video.Texture? render_ellipsized_to_texture (
            SDL.Video.Renderer renderer,
            SDLTTF.Font font,
            string text,
            SDL.Video.Color color,
            int max_width,
            out int out_tw,
            out int out_th
        ) {
            out_tw = 0;
            out_th = 0;
            int tw, th;
            font.get_size (text, out tw, out th);

            string display_text = text;
            if (tw > max_width) {
                int extent, count;
                int ellipsis_w, ellipsis_h;
                font.get_size ("\xe2\x80\xa6", out ellipsis_w, out ellipsis_h);
                int available = max_width - ellipsis_w;
                if (available > 0) {
                    font.measure_text (text, available, out extent, out count);
                    if (count > 0) {
                        display_text = text.substring (0, text.index_of_nth_char (count)) + "\xe2\x80\xa6";
                    } else {
                        display_text = "\xe2\x80\xa6";
                    }
                } else {
                    display_text = "\xe2\x80\xa6";
                }
            }

            var surface = font.render (display_text, color);
            if (surface == null) return null;
            var texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            if (texture == null) return null;
            texture.query (null, null, out out_tw, out out_th);
            return texture;
        }
    }
}
