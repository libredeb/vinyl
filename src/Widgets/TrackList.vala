/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2024 Juan Pablo Lozano <libredeb@gmail.com>
 */

namespace Vinyl.Widgets {
    public class TrackList : GLib.Object {
        private Gee.ArrayList<Track> track_widgets = new Gee.ArrayList<Track> ();
        private int item_height;
        private int visible_items = 0;
        private int top_index = 0;
        public int focused_index = 0;
        public bool is_focused = false;
        private SDL.Video.Rect rect;

        private int revealed_count = 0;
        private uint last_reveal_ms = 0;
        private const uint REVEAL_INTERVAL_MS = 50;

        public TrackList (
            SDL.Video.Renderer renderer,
            Gee.ArrayList<Vinyl.Library.Track> tracks,
            int x, int y, int w, int h
        ) {
            this.rect = { x, y, w, h };
            compute_item_height (tracks.size);
            rebuild_widgets (renderer, tracks);
            this.revealed_count = 0;
            this.last_reveal_ms = SDL.Timer.get_ticks ();
        }

        private void compute_item_height (int count) {
            int base_height = 80;
            this.visible_items = (int) this.rect.h / base_height;
            if (this.visible_items < 1) {
                this.visible_items = 1;
            }
            this.item_height = (int) this.rect.h / this.visible_items;
        }

        /** Replaces the library contents (e.g. after background DB sync). */
        public void reload_tracks (
            SDL.Video.Renderer renderer,
            Gee.ArrayList<Vinyl.Library.Track> tracks
        ) {
            int old_focused = focused_index;
            int64 old_id = -1;
            string? old_path = null;
            if (focused_index >= 0 && focused_index < track_widgets.size) {
                var t = track_widgets.get (focused_index).track;
                old_id = t.db_row_id;
                old_path = t.file_path;
            }
            track_widgets.clear ();
            compute_item_height (tracks.size);
            rebuild_widgets (renderer, tracks);
            this.revealed_count = 0;
            this.last_reveal_ms = SDL.Timer.get_ticks ();
            focused_index = 0;
            top_index = 0;
            if (track_widgets.size > 0) {
                if (old_id >= 0) {
                    for (int i = 0; i < track_widgets.size; i++) {
                        if (track_widgets.get (i).track.db_row_id == old_id) {
                            focused_index = i;
                            break;
                        }
                    }
                } else if (old_path != null) {
                    for (int i = 0; i < track_widgets.size; i++) {
                        if (track_widgets.get (i).track.file_path == old_path) {
                            focused_index = i;
                            break;
                        }
                    }
                } else {
                    focused_index = int.min (old_focused, track_widgets.size - 1);
                }
                if (focused_index >= top_index + visible_items) {
                    top_index = focused_index - visible_items + 1;
                }
                if (focused_index < top_index) {
                    top_index = focused_index;
                }
            }
        }

        private void rebuild_widgets (
            SDL.Video.Renderer renderer,
            Gee.ArrayList<Vinyl.Library.Track> tracks
        ) {
            foreach (var track in tracks) {
                track_widgets.add (new Track (renderer, track, rect.x, 0, (int) rect.w, item_height));
            }
        }

        public void scroll_up () {
            if (focused_index > 0) {
                focused_index--;
                if (focused_index < top_index) {
                    top_index = focused_index;
                }
            }
        }

        public void scroll_down () {
            int max_index = int.min (track_widgets.size, revealed_count) - 1;
            if (focused_index < max_index) {
                focused_index++;
                if (focused_index >= top_index + visible_items) {
                    top_index = focused_index - visible_items + 1;
                }
            }
        }

        public void render (SDL.Video.Renderer renderer, SDLTTF.Font font, SDLTTF.Font small_font) {
            tick_reveal ();
            int renderable = int.min (revealed_count, track_widgets.size);
            for (int i = top_index; i < top_index + visible_items && i < renderable; i++) {
                var widget = track_widgets.get (i);
                widget.focused = (i == focused_index) && this.is_focused;
                widget.rect.y = this.rect.y + ((i - top_index) * item_height);
                widget.render (renderer, font, small_font);
            }
        }

        private void tick_reveal () {
            if (revealed_count >= track_widgets.size) return;
            uint now = SDL.Timer.get_ticks ();
            while (revealed_count < track_widgets.size &&
                   now - last_reveal_ms >= REVEAL_INTERVAL_MS) {
                revealed_count++;
                last_reveal_ms += REVEAL_INTERVAL_MS;
            }
        }

        public bool is_clicked (int mouse_x, int mouse_y, out Vinyl.Library.Track track) {
            int renderable = int.min (revealed_count, track_widgets.size);
            for (int i = top_index; i < top_index + visible_items && i < renderable; i++) {
                var widget = track_widgets.get (i);
                if (
                    mouse_x >= widget.rect.x && mouse_x <= widget.rect.x + widget.rect.w &&
                    mouse_y >= widget.rect.y && mouse_y <= widget.rect.y + widget.rect.h
                ) {
                    track = widget.track;
                    this.focused_index = i;
                    return true;
                }
            }
            track = null;
            return false;
        }

        public Vinyl.Library.Track? get_focused_track () {
            int renderable = int.min (revealed_count, track_widgets.size);
            if (focused_index >= 0 && focused_index < renderable) {
                return track_widgets.get (focused_index).track;
            }
            return null;
        }

        public void update_cover_art (int64 db_row_id, string cover_path) {
            foreach (var widget in track_widgets) {
                if (widget.track.db_row_id == db_row_id) {
                    widget.refresh_cover (cover_path);
                    break;
                }
            }
        }

        public int get_total_items () {
            return track_widgets.size;
        }

        public Gee.ArrayList<Vinyl.Library.Track> get_tracks () {
            var tracks = new Gee.ArrayList<Vinyl.Library.Track> ();
            foreach (var widget in track_widgets) {
                tracks.add (widget.track);
            }
            return tracks;
        }
    }
}
