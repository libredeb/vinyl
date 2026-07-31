/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2016 Juan Pablo Lozano <libredeb@gmail.com>
 */
namespace Vinyl.Widgets {
    public class NowPlaying : Object {
        private unowned SDL.Video.Renderer renderer;
        private Vinyl.Library.Track track;
        private SDL.Video.Texture? cover_texture;
        public PlayerControls player_controls;
        private SDL.Video.Rect progress_bar_rect;

        private float progress = 0.5f;
        private SDL.Video.Texture? progressbar_slider_texture;

        public IconButton favorite_button;

        private int x;
        private int y;
        private int width;
        private int height;

        private string current_time_str = "0:00";
        private string remaining_time_str = "0:00";

        private const int MARQUEE_PADDING = 40;
        private const int MARQUEE_GAP = 80;
        private const double MARQUEE_SPEED = 50.0;

        private SDL.Video.Texture? cached_title_texture = null;
        private int cached_title_tw = 0;
        private int cached_title_th = 0;
        private SDL.Video.Texture? cached_artist_texture = null;
        private int cached_artist_tw = 0;
        private int cached_artist_th = 0;
        private SDL.Video.Texture? cached_album_texture = null;
        private int cached_album_tw = 0;
        private int cached_album_th = 0;
        private SDL.Video.Texture? cached_time_texture = null;
        private int cached_time_tw = 0;
        private int cached_time_th = 0;
        private string cached_time_str = "";
        private SDL.Video.Texture? cached_remaining_texture = null;
        private int cached_remaining_tw = 0;
        private int cached_remaining_th = 0;
        private string cached_remaining_str = "";

        public NowPlaying (
            SDL.Video.Renderer renderer,
            Vinyl.Library.Track track,
            int x, int y, int width, int height,
            int current_track_index, int total_tracks
        ) {
            this.renderer = renderer;
            this.track = track;
            this.x = x;
            this.y = y;
            this.width = width;
            this.height = height;

            if (track.album_art_path != null) {
                var surface = SDLImage.load (track.album_art_path);
                if (surface != null) {
                    this.cover_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
                }
            }
            this.player_controls = new PlayerControls (renderer, x, y + height - 100, width, 100);
            this.player_controls.update_state (current_track_index, total_tracks);
            this.player_controls.update_seek_state (0, 0);

            this.progressbar_slider_texture = SDLImage.load_texture (renderer, Constants.PROGRESSBAR_SLIDER_PATH);

            string fav_icon = track.favorite
                ? Constants.FAVORITES_ON_ICON_PATH
                : Constants.FAVORITES_OFF_ICON_PATH;
            this.favorite_button = new IconButton (
                renderer, fav_icon,
                x + width - 45 - 20, y + 10,
                45, 34
            );
        }

        public void update_track (Vinyl.Library.Track new_track) {
            this.track = new_track;
            if (track.album_art_path != null) {
                var surface = SDLImage.load (track.album_art_path);
                if (surface != null) {
                    this.cover_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
                } else {
                    this.cover_texture = null;
                }
            } else {
                this.cover_texture = null;
            }
            invalidate_track_textures ();
            update_favorite_icon ();
        }

        private void invalidate_track_textures () {
            cached_title_texture = null;
            cached_artist_texture = null;
            cached_album_texture = null;
        }

        public void update_favorite_icon () {
            string icon = track.favorite
                ? Constants.FAVORITES_ON_ICON_PATH
                : Constants.FAVORITES_OFF_ICON_PATH;
            favorite_button.set_texture (renderer, icon);
        }

        public Vinyl.Library.Track get_track () {
            return this.track;
        }

        public void update_progress (int64 position, int64 duration) {
            if (duration > 0) {
                this.progress = (float)position / (float)duration;
            } else {
                this.progress = 0;
            }
            player_controls.update_seek_state (position, duration);
            update_time_display (position, duration);
        }

        public void sync_ui_after_relative_seek (Vinyl.Player player) {
            int64 duration = player.get_duration ();
            if (duration <= 0) {
                return;
            }
            int64 position = (int64) (duration * (double) this.progress);
            if (position > duration) {
                position = duration;
            }
            player_controls.update_seek_state (position, duration);
            update_time_display (position, duration);
        }

        private void update_time_display (int64 position, int64 duration) {
            var pos_seconds = position / Gst.SECOND;
            var dur_seconds = duration / Gst.SECOND;
            int64 rem_seconds = dur_seconds - pos_seconds;
            if (rem_seconds < 0) {
                rem_seconds = 0;
            }

            this.current_time_str = (pos_seconds / 60).to_string () + ":" +
                "%02d".printf ((int) (pos_seconds % 60));
            this.remaining_time_str = "-" + (rem_seconds / 60).to_string () + ":" +
                "%02d".printf ((int) (rem_seconds % 60));
        }

        public void seek (float amount, Vinyl.Player player) {
            this.progress += amount;
            if (this.progress < 0) {
                this.progress = 0;
            }
            if (this.progress > 1) {
                this.progress = 1;
            }
            var duration = player.get_duration ();
            if (duration > 0) {
                var new_position = (int64) (duration * this.progress);
                player.seek (new_position);
            }
        }

        public void render (
            SDL.Video.Renderer renderer,
            SDLTTF.Font? font,
            SDLTTF.Font? font_bold,
            SDLTTF.Font? font_small
        ) {
            favorite_button.render (renderer);

            int art_size = 300;
            int art_x = this.x + (this.width - art_size) / 2;
            int art_y = this.y + 40;
            if (cover_texture != null) {
                renderer.copy (cover_texture, null, {art_x, art_y, art_size, art_size});
            } else {
                renderer.set_draw_color (50, 50, 60, 255);
                renderer.fill_rect ({art_x, art_y, art_size, art_size});
            }

            int info_y = art_y + art_size + 20;
            int max_width = this.width - MARQUEE_PADDING * 2;

            ensure_title_texture (font_bold);
            if (cached_title_texture != null) {
                if (cached_title_tw <= max_width) {
                    int tx = this.x + (this.width - cached_title_tw) / 2;
                    renderer.copy (cached_title_texture, null, {tx, info_y, cached_title_tw, cached_title_th});
                } else {
                    render_marquee (cached_title_texture, cached_title_tw, cached_title_th, info_y, max_width);
                }
            }
            info_y += 40;

            ensure_artist_texture (font);
            if (cached_artist_texture != null) {
                if (cached_artist_tw <= max_width) {
                    int tx = this.x + (this.width - cached_artist_tw) / 2;
                    renderer.copy (cached_artist_texture, null, {tx, info_y, cached_artist_tw, cached_artist_th});
                } else {
                    render_marquee (cached_artist_texture, cached_artist_tw, cached_artist_th, info_y, max_width);
                }
            }
            info_y += 30;

            ensure_album_texture (font_small);
            if (cached_album_texture != null) {
                if (cached_album_tw <= max_width) {
                    int tx = this.x + (this.width - cached_album_tw) / 2;
                    renderer.copy (cached_album_texture, null, {tx, info_y, cached_album_tw, cached_album_th});
                } else {
                    render_marquee (cached_album_texture, cached_album_tw, cached_album_th, info_y, max_width);
                }
            }

            int progress_y = info_y + 30;
            int progress_width = this.width - 140;
            int progress_x = this.x + 70;

            progress_bar_rect = SDL.Video.Rect () { x = progress_x, y = progress_y, w = progress_width, h = 9 };
            renderer.set_draw_color (80, 80, 90, 255);
            Vinyl.Utils.Drawing.draw_rounded_rect (renderer, progress_bar_rect);

            int progress_width_pixels = (int) (progress_width * progress);
            var progress_bar_fg = SDL.Video.Rect () {
                x = progress_x, y = progress_y, w = progress_width_pixels, h = 9
            };
            renderer.set_draw_color (255, 157, 17, 255);
            if (progress_width_pixels > 0) {
                Vinyl.Utils.Drawing.draw_rounded_rect (renderer, progress_bar_fg);
            }

            if (progressbar_slider_texture != null) {
                int slider_width = 0;
                int slider_height = 0;
                progressbar_slider_texture.query (null, null, out slider_width, out slider_height);
                int slider_x = progress_x + progress_width_pixels - (slider_width / 2);
                int slider_y = progress_y + 4 - (slider_height / 2);
                renderer.copy (progressbar_slider_texture, null, {slider_x, slider_y, slider_width, slider_height});
            }

            render_time_text (renderer, font_small, this.x + 70, progress_y + 20, false);
            render_remaining_text (renderer, font_small, this.x + 70 + progress_width, progress_y + 20);

            player_controls.render ();
        }

        private void ensure_title_texture (SDLTTF.Font? font) {
            if (cached_title_texture != null || font == null) return;
            var surface = font.render (track.title, {255, 255, 255, 255});
            if (surface == null) return;
            cached_title_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            if (cached_title_texture != null) {
                cached_title_texture.query (null, null, out cached_title_tw, out cached_title_th);
            }
        }

        private void ensure_artist_texture (SDLTTF.Font? font) {
            if (cached_artist_texture != null || font == null) return;
            var surface = font.render (track.artist, {255, 255, 255, 255});
            if (surface == null) return;
            cached_artist_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            if (cached_artist_texture != null) {
                cached_artist_texture.query (null, null, out cached_artist_tw, out cached_artist_th);
            }
        }

        private void ensure_album_texture (SDLTTF.Font? font) {
            if (cached_album_texture != null || font == null) return;
            var surface = font.render (track.album, {255, 255, 255, 255});
            if (surface == null) return;
            cached_album_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            if (cached_album_texture != null) {
                cached_album_texture.query (null, null, out cached_album_tw, out cached_album_th);
            }
        }

        private void render_time_text (SDL.Video.Renderer renderer, SDLTTF.Font? font, int tx, int ty, bool unused) {
            if (font == null) return;
            if (cached_time_str != current_time_str) {
                cached_time_str = current_time_str;
                var surface = font.render (current_time_str, {255, 255, 255, 255});
                if (surface == null) return;
                cached_time_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
                if (cached_time_texture != null) {
                    cached_time_texture.query (null, null, out cached_time_tw, out cached_time_th);
                }
            }
            if (cached_time_texture != null) {
                renderer.copy (cached_time_texture, null, {tx, ty, cached_time_tw, cached_time_th});
            }
        }

        private void render_remaining_text (SDL.Video.Renderer renderer, SDLTTF.Font? font, int right_x, int ty) {
            if (font == null) return;
            if (cached_remaining_str != remaining_time_str) {
                cached_remaining_str = remaining_time_str;
                var surface = font.render (remaining_time_str, {255, 255, 255, 255});
                if (surface == null) return;
                cached_remaining_texture = SDL.Video.Texture.create_from_surface (renderer, surface);
                if (cached_remaining_texture != null) {
                    cached_remaining_texture.query (null, null, out cached_remaining_tw, out cached_remaining_th);
                }
            }
            if (cached_remaining_texture != null) {
                renderer.copy (cached_remaining_texture, null,
                    {right_x - cached_remaining_tw, ty, cached_remaining_tw, cached_remaining_th});
            }
        }

        private void render_marquee (
            SDL.Video.Texture texture,
            int text_width, int text_height,
            int y, int max_width
        ) {
            int area_x = this.x + MARQUEE_PADDING;
            int cycle_width = text_width + MARQUEE_GAP;
            uint ticks = SDL.Timer.get_ticks ();
            int offset = (int) ((ticks * MARQUEE_SPEED / 1000.0) % cycle_width);

            render_marquee_copy (texture, text_width, text_height, y, area_x, max_width, -offset);
            render_marquee_copy (texture, text_width, text_height, y, area_x, max_width, -offset + cycle_width);
        }

        private void render_marquee_copy (
            SDL.Video.Texture texture,
            int tw, int th,
            int y,
            int area_x, int area_w,
            int rel_x
        ) {
            if (rel_x >= area_w || rel_x + tw <= 0) {
                return;
            }
            int src_x = (rel_x < 0) ? -rel_x : 0;
            int dst_x = area_x + int.max (rel_x, 0);
            int vis_w = int.min (tw - src_x, area_w - int.max (rel_x, 0));
            if (vis_w <= 0) {
                return;
            }
            renderer.copy (texture, {src_x, 0, vis_w, th}, {dst_x, y, vis_w, th});
        }
    }
}
