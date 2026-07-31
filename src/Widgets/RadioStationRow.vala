/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2024 Juan Pablo Lozano <libredeb@gmail.com>
 */

namespace Vinyl.Widgets {
    public class RadioStationRow : GLib.Object {
        public Vinyl.Radio.RadioStation station { get; private set; }
        private SDL.Video.Texture? flag_texture;
        private static SDL.Video.Texture? shared_connecting_texture = null;
        public SDL.Video.Rect rect;
        public bool focused = false;
        public bool is_active = false;

        private SDL.Video.Texture? cached_name_texture = null;
        private SDL.Video.Texture? cached_country_texture = null;
        private int cached_name_tw = 0;
        private int cached_name_th = 0;
        private int cached_country_tw = 0;
        private int cached_country_th = 0;
        private int cached_max_text_w = -1;

        public RadioStationRow (
            SDL.Video.Renderer renderer,
            Vinyl.Radio.RadioStation station,
            int x, int y, int w, int h
        ) {
            this.station = station;
            this.rect = { x, y, w, h };

            load_flag (renderer, station);

            if (shared_connecting_texture == null) {
                var conn_surface = SDLImage.load (Constants.CONNECTING_ICON_PATH);
                if (conn_surface != null) {
                    shared_connecting_texture = SDL.Video.Texture.create_from_surface (renderer, conn_surface);
                }
            }
        }

        public void bind_station (SDL.Video.Renderer renderer, Vinyl.Radio.RadioStation new_station) {
            if (this.station == new_station) return;
            bool same_flag = (this.station.country_code == new_station.country_code);
            this.station = new_station;
            cached_name_texture = null;
            cached_country_texture = null;
            cached_max_text_w = -1;
            if (!same_flag) {
                load_flag (renderer, new_station);
            }
        }

        private void load_flag (SDL.Video.Renderer renderer, Vinyl.Radio.RadioStation station) {
            var flag_path = station.get_flag_path ();
            var surface = SDLImage.load (flag_path);
            if (surface == null) {
                warning ("Could not load flag: %s – %s", flag_path, SDL.get_error ());
                flag_texture = null;
            } else {
                this.flag_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            }
        }

        public void render (SDL.Video.Renderer renderer, SDLTTF.Font font, SDLTTF.Font small_font) {
            if (focused) {
                renderer.set_draw_color (75, 45, 32, 255);
            } else if (is_active) {
                renderer.set_draw_color (50, 35, 15, 255);
            } else {
                renderer.set_draw_color (20, 20, 25, 255);
            }
            renderer.fill_rect (this.rect);

            var flag_h = (int)(this.rect.h * 0.6);
            var flag_w = flag_h;
            var flag_dest = SDL.Video.Rect () {
                x = this.rect.x + 20,
                y = (int)(this.rect.y + (this.rect.h / 2) - (flag_h / 2)),
                w = flag_w,
                h = flag_h
            };
            if (flag_texture != null) {
                renderer.copy (this.flag_texture, null, flag_dest);
            }

            int text_x = (int)(flag_dest.x + flag_dest.w + 20);
            int eq_reserve = is_active ? 50 : 0;
            int max_text_w = this.rect.x + (int) this.rect.w - text_x - 20 - eq_reserve;

            if (cached_max_text_w != max_text_w) {
                cached_name_texture = null;
                cached_country_texture = null;
                cached_max_text_w = max_text_w;
            }

            ensure_name_texture (renderer, font, max_text_w);
            if (cached_name_texture != null) {
                int dest_y = (int)(this.rect.y + (this.rect.h / 2)) - cached_name_th;
                renderer.copy (cached_name_texture, null, {text_x, dest_y, cached_name_tw, cached_name_th});
            }

            ensure_country_texture (renderer, small_font, max_text_w);
            if (cached_country_texture != null) {
                int dest_y = (int)(this.rect.y + (this.rect.h / 2));
                renderer.copy (cached_country_texture, null, {text_x, dest_y, cached_country_tw, cached_country_th});
            }

            if (is_active) {
                render_spinner (renderer);
            }
        }

        private void ensure_name_texture (SDL.Video.Renderer renderer, SDLTTF.Font font, int max_width) {
            if (cached_name_texture != null) return;
            cached_name_texture = render_ellipsized_to_texture (
                renderer, font, this.station.station_name, {255, 255, 255, 255}, max_width,
                out cached_name_tw, out cached_name_th);
        }

        private void ensure_country_texture (SDL.Video.Renderer renderer, SDLTTF.Font font, int max_width) {
            if (cached_country_texture != null) return;
            cached_country_texture = render_ellipsized_to_texture (
                renderer, font, this.station.country_name, {200, 200, 200, 255}, max_width,
                out cached_country_tw, out cached_country_th);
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

        private void render_spinner (SDL.Video.Renderer renderer) {
            if (shared_connecting_texture == null) return;

            int tex_w, tex_h;
            shared_connecting_texture.query (null, null, out tex_w, out tex_h);

            int dest_h = 28;
            int dest_w = (int)(dest_h * ((double) tex_w / tex_h));
            int dest_x = this.rect.x + (int) this.rect.w - 20 - dest_w;
            int dest_y = this.rect.y + (int) this.rect.h / 2 - dest_h / 2;
            var dest = SDL.Video.Rect () { x = dest_x, y = dest_y, w = dest_w, h = dest_h };

            double angle = (SDL.Timer.get_ticks () * 0.18) % 360.0;
            renderer.copyex (shared_connecting_texture, null, dest, angle, null,
                SDL.Video.RendererFlip.NONE);
        }
    }
}
