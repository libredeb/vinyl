/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2024 Juan Pablo Lozano <libredeb@gmail.com>
 */

namespace Vinyl.Widgets {
    public class TrackList : GLib.Object {
        private Gee.ArrayList<Vinyl.Library.Track> tracks = new Gee.ArrayList<Vinyl.Library.Track> ();
        private Track?[] pool;
        private int pool_size = 0;
        private int item_height;
        private int visible_items = 0;
        private int top_index = 0;
        public int focused_index = 0;
        public bool is_focused = false;
        private SDL.Video.Rect rect;

        private int revealed_count = 0;
        private uint last_reveal_ms = 0;
        private const uint REVEAL_INTERVAL_MS = 50;

        private unowned SDL.Video.Renderer renderer;

        public TrackList (
            SDL.Video.Renderer renderer,
            Gee.ArrayList<Vinyl.Library.Track> tracks,
            int x, int y, int w, int h
        ) {
            this.renderer = renderer;
            this.rect = { x, y, w, h };
            compute_item_height (tracks.size);
            this.tracks = tracks;
            allocate_pool ();
            bind_visible ();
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

        private void allocate_pool () {
            pool_size = visible_items + 2;
            pool = new Track[pool_size];
            var placeholder = tracks.size > 0 ? tracks.get (0) : null;
            if (placeholder == null) return;
            for (int i = 0; i < pool_size; i++) {
                pool[i] = new Track (renderer, placeholder, rect.x, 0, (int) rect.w, item_height);
            }
        }

        private void bind_visible () {
            if (tracks.size == 0) return;
            int renderable = int.min (revealed_count, tracks.size);
            int end = int.min (top_index + visible_items, renderable);
            for (int i = top_index; i < end; i++) {
                int slot = i % pool_size;
                pool[slot].bind_track (tracks.get (i));
            }
        }

        /** Replaces the library contents (e.g. after background DB sync). */
        public void reload_tracks (
            SDL.Video.Renderer renderer,
            Gee.ArrayList<Vinyl.Library.Track> new_tracks
        ) {
            int64 old_id = -1;
            string? old_path = null;
            int old_focused = focused_index;
            if (focused_index >= 0 && focused_index < tracks.size) {
                var t = tracks.get (focused_index);
                old_id = t.db_row_id;
                old_path = t.file_path;
            }

            this.renderer = renderer;
            this.tracks = new_tracks;
            compute_item_height (new_tracks.size);

            bool need_realloc = (visible_items + 2) != pool_size
                || (new_tracks.size > 0 && (pool_size == 0 || pool[0] == null));
            if (need_realloc) {
                allocate_pool ();
            }

            this.revealed_count = 0;
            this.last_reveal_ms = SDL.Timer.get_ticks ();
            focused_index = 0;
            top_index = 0;

            if (tracks.size > 0) {
                if (old_id >= 0) {
                    for (int i = 0; i < tracks.size; i++) {
                        if (tracks.get (i).db_row_id == old_id) {
                            focused_index = i;
                            break;
                        }
                    }
                } else if (old_path != null) {
                    for (int i = 0; i < tracks.size; i++) {
                        if (tracks.get (i).file_path == old_path) {
                            focused_index = i;
                            break;
                        }
                    }
                } else {
                    focused_index = int.min (old_focused, tracks.size - 1);
                }
                if (focused_index >= top_index + visible_items) {
                    top_index = focused_index - visible_items + 1;
                }
                if (focused_index < top_index) {
                    top_index = focused_index;
                }
            }
            bind_visible ();
        }

        public void scroll_up () {
            if (focused_index > 0) {
                focused_index--;
                if (focused_index < top_index) {
                    top_index = focused_index;
                }
                bind_visible ();
            }
        }

        public void scroll_down () {
            int max_index = int.min (tracks.size, revealed_count) - 1;
            if (focused_index < max_index) {
                focused_index++;
                if (focused_index >= top_index + visible_items) {
                    top_index = focused_index - visible_items + 1;
                }
                bind_visible ();
            }
        }

        public void render (SDL.Video.Renderer renderer, SDLTTF.Font font, SDLTTF.Font small_font) {
            tick_reveal ();
            if (tracks.size == 0) return;
            int renderable = int.min (revealed_count, tracks.size);
            int end = int.min (top_index + visible_items, renderable);
            for (int i = top_index; i < end; i++) {
                int slot = i % pool_size;
                var widget = pool[slot];
                widget.focused = (i == focused_index) && this.is_focused;
                widget.rect.y = this.rect.y + ((i - top_index) * item_height);
                widget.render (renderer, font, small_font);
            }
        }

        private void tick_reveal () {
            if (revealed_count >= tracks.size) return;
            uint now = SDL.Timer.get_ticks ();
            while (revealed_count < tracks.size &&
                   now - last_reveal_ms >= REVEAL_INTERVAL_MS) {
                revealed_count++;
                last_reveal_ms += REVEAL_INTERVAL_MS;
            }
            if (revealed_count > 0) {
                bind_visible ();
            }
        }

        public bool is_clicked (int mouse_x, int mouse_y, out Vinyl.Library.Track track) {
            int renderable = int.min (revealed_count, tracks.size);
            int end = int.min (top_index + visible_items, renderable);
            for (int i = top_index; i < end; i++) {
                int slot = i % pool_size;
                var widget = pool[slot];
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
            int renderable = int.min (revealed_count, tracks.size);
            if (focused_index >= 0 && focused_index < renderable) {
                return tracks.get (focused_index);
            }
            return null;
        }

        public void update_cover_art (int64 db_row_id, string cover_path) {
            for (int i = 0; i < tracks.size; i++) {
                if (tracks.get (i).db_row_id == db_row_id) {
                    tracks.get (i).album_art_path = cover_path;
                    int renderable = int.min (revealed_count, tracks.size);
                    int end = int.min (top_index + visible_items, renderable);
                    if (i >= top_index && i < end) {
                        int slot = i % pool_size;
                        pool[slot].refresh_cover (cover_path);
                    }
                    break;
                }
            }
        }

        public int get_total_items () {
            return tracks.size;
        }

        public Gee.ArrayList<Vinyl.Library.Track> get_tracks () {
            return tracks;
        }
    }
}
