/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2024 Juan Pablo Lozano <libredeb@gmail.com>
 */

namespace Vinyl.Widgets {
    public class RadioStationList : GLib.Object {
        private Gee.ArrayList<Vinyl.Radio.RadioStation> stations = new Gee.ArrayList<Vinyl.Radio.RadioStation> ();
        private RadioStationRow?[] pool;
        private int pool_size = 0;
        private int item_height;
        private int visible_items = 0;
        private int top_index = 0;
        public int focused_index = 0;
        public bool is_focused = false;
        private SDL.Video.Rect rect;
        private unowned SDL.Video.Renderer renderer;

        public string? active_station_code { get; set; default = null; }

        public RadioStationList (
            SDL.Video.Renderer renderer,
            Gee.ArrayList<Vinyl.Radio.RadioStation> stations,
            int x, int y, int w, int h
        ) {
            this.renderer = renderer;
            this.rect = { x, y, w, h };
            int base_height = 80;
            this.visible_items = h / base_height;
            if (this.visible_items < 1) {
                this.visible_items = 1;
            }
            this.item_height = h / this.visible_items;
            this.stations = stations;
            allocate_pool ();
            bind_visible ();
        }

        private void allocate_pool () {
            pool_size = visible_items + 2;
            pool = new RadioStationRow[pool_size];
            if (stations.size == 0) return;
            var placeholder = stations.get (0);
            for (int i = 0; i < pool_size; i++) {
                pool[i] = new RadioStationRow (renderer, placeholder, rect.x, 0, (int) rect.w, item_height);
            }
        }

        private void bind_visible () {
            if (stations.size == 0) return;
            int end = int.min (top_index + visible_items, stations.size);
            for (int i = top_index; i < end; i++) {
                int slot = i % pool_size;
                pool[slot].bind_station (renderer, stations.get (i));
            }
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
            if (focused_index < stations.size - 1) {
                focused_index++;
                if (focused_index >= top_index + visible_items) {
                    top_index = focused_index - visible_items + 1;
                }
                bind_visible ();
            }
        }

        public void render (SDL.Video.Renderer renderer, SDLTTF.Font font, SDLTTF.Font small_font) {
            if (stations.size == 0) return;
            int end = int.min (top_index + visible_items, stations.size);
            for (int i = top_index; i < end; i++) {
                int slot = i % pool_size;
                var row = pool[slot];
                row.focused = (i == focused_index) && this.is_focused;
                row.is_active = (active_station_code != null &&
                    row.station.country_code == active_station_code);
                row.rect.y = this.rect.y + ((i - top_index) * item_height);
                row.render (renderer, font, small_font);
            }
        }

        public bool is_clicked (int mouse_x, int mouse_y, out Vinyl.Radio.RadioStation? station) {
            int end = int.min (top_index + visible_items, stations.size);
            for (int i = top_index; i < end; i++) {
                int slot = i % pool_size;
                var row = pool[slot];
                if (
                    mouse_x >= row.rect.x && mouse_x <= row.rect.x + row.rect.w &&
                    mouse_y >= row.rect.y && mouse_y <= row.rect.y + row.rect.h
                ) {
                    station = row.station;
                    this.focused_index = i;
                    return true;
                }
            }
            station = null;
            return false;
        }

        public Vinyl.Radio.RadioStation? get_focused_station () {
            if (focused_index >= 0 && focused_index < stations.size) {
                return stations.get (focused_index);
            }
            return null;
        }

        public int get_total_items () {
            return stations.size;
        }
    }
}
