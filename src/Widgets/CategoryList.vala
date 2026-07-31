/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2024 Juan Pablo Lozano <libredeb@gmail.com>
 */

namespace Vinyl.Widgets {
    public class CategoryList : GLib.Object {
        private Gee.ArrayList<string> items = new Gee.ArrayList<string> ();
        private SDL.Video.Texture? arrow_texture;
        private bool use_initials = false;
        private SDL.Video.Texture?[] item_textures;
        private bool has_item_textures = false;
        private SDL.Video.Texture? default_icon_texture;
        private int item_height;
        private int visible_items = 0;
        private int top_index = 0;
        public int focused_index = 0;
        public bool is_focused = false;
        private SDL.Video.Rect rect;

        private SDL.Video.Texture?[] cached_name_textures;
        private int[] cached_name_tw;
        private int[] cached_name_th;
        private SDL.Video.Texture?[] cached_initial_textures;
        private int[] cached_initial_tw;
        private int[] cached_initial_th;

        public CategoryList (
            SDL.Video.Renderer renderer,
            Gee.ArrayList<string> names,
            int x, int y, int w, int h,
            bool use_initials = false,
            Gee.HashMap<string, string?>? cover_paths = null
        ) {
            this.rect = { x, y, w, h };
            this.items.add_all (names);
            this.use_initials = use_initials;

            int base_height = 120;
            this.visible_items = h / base_height;
            if (this.visible_items < 1) {
                this.visible_items = 1;
            }
            this.item_height = h / this.visible_items;

            this.item_textures = new SDL.Video.Texture?[this.items.size];
            if (cover_paths != null) {
                this.has_item_textures = true;
                for (int i = 0; i < this.items.size; i++) {
                    string name = this.items.get (i);
                    if (cover_paths.has_key (name) && cover_paths.get (name) != null) {
                        var surface = SDLImage.load (cover_paths.get (name));
                        if (surface != null) {
                            this.item_textures[i] =
                                SDL.Video.Texture.create_from_surface (renderer, surface);
                        }
                    }
                }
                var default_surface = SDLImage.load (Constants.DEFAULT_COVER_ICON_PATH);
                if (default_surface != null) {
                    this.default_icon_texture =
                        SDL.Video.Texture.create_from_surface (renderer, default_surface);
                }
            }

            var arrow_surface = SDLImage.load (Constants.ARROW_RIGHT_ICON_PATH);
            if (arrow_surface != null) {
                this.arrow_texture = SDL.Video.Texture.create_from_surface (renderer, arrow_surface);
            }

            cached_name_textures = new SDL.Video.Texture?[this.items.size];
            cached_name_tw = new int[this.items.size];
            cached_name_th = new int[this.items.size];
            cached_initial_textures = new SDL.Video.Texture?[this.items.size];
            cached_initial_tw = new int[this.items.size];
            cached_initial_th = new int[this.items.size];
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
            if (focused_index < items.size - 1) {
                focused_index++;
                if (focused_index >= top_index + visible_items) {
                    top_index = focused_index - visible_items + 1;
                }
            }
        }

        public void render (SDL.Video.Renderer renderer, SDLTTF.Font font) {
            for (int i = top_index; i < top_index + visible_items && i < items.size; i++) {
                bool row_focused = (i == focused_index) && this.is_focused;
                int row_y = this.rect.y + ((i - top_index) * item_height);
                var row_rect = SDL.Video.Rect () {
                    x = this.rect.x, y = row_y,
                    w = this.rect.w, h = item_height
                };

                if (row_focused) {
                    renderer.set_draw_color (40, 40, 50, 255);
                } else {
                    renderer.set_draw_color (20, 20, 25, 255);
                }
                renderer.fill_rect (row_rect);

                var icon_h = (int)(item_height * 0.6);
                var icon_w = icon_h;
                var icon_dest = SDL.Video.Rect () {
                    x = row_rect.x + 40,
                    y = (int)(row_y + (item_height / 2) - (icon_h / 2)),
                    w = icon_w, h = icon_h
                };
                if (use_initials) {
                    renderer.set_draw_color (245, 197, 24, 255);
                    renderer.fill_rect (icon_dest);
                    ensure_initial_texture (renderer, font, i);
                    if (cached_initial_textures[i] != null) {
                        int ix = (int) icon_dest.x + ((int) icon_dest.w - cached_initial_tw[i]) / 2;
                        int iy = (int) icon_dest.y + ((int) icon_dest.h - cached_initial_th[i]) / 2;
                        renderer.copy (cached_initial_textures[i], null,
                            {ix, iy, cached_initial_tw[i], cached_initial_th[i]});
                    }
                } else if (has_item_textures) {
                    if (item_textures[i] != null) {
                        renderer.copy (item_textures[i], null, icon_dest);
                    } else if (default_icon_texture != null) {
                        renderer.copy (default_icon_texture, null, icon_dest);
                    }
                }

                int text_x = (int) icon_dest.x + (int) icon_dest.w + 40;
                int max_tw = (int) row_rect.w - text_x - 90;
                ensure_name_texture (renderer, font, i, max_tw);
                if (cached_name_textures[i] != null) {
                    int dest_y = (int)(row_y + (item_height / 2)) - (cached_name_th[i] / 2);
                    renderer.copy (cached_name_textures[i], null,
                        {text_x, dest_y, cached_name_tw[i], cached_name_th[i]});
                }

                if (arrow_texture != null) {
                    renderer.copy (arrow_texture, null, {
                        (int)(row_rect.x + row_rect.w - 50 - 40),
                        (int)(row_y + (item_height / 2) - (16)),
                        24, 32
                    });
                }
            }
        }

        private void ensure_name_texture (SDL.Video.Renderer renderer, SDLTTF.Font font, int index, int max_width) {
            if (cached_name_textures[index] != null) return;
            string text = items.get (index);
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

            var surface = font.render (display_text, {255, 255, 255, 255});
            if (surface == null) return;
            var texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            if (texture == null) return;
            texture.query (null, null, out cached_name_tw[index], out cached_name_th[index]);
            cached_name_textures[index] = (owned) texture;
        }

        private void ensure_initial_texture (SDL.Video.Renderer renderer, SDLTTF.Font font, int index) {
            if (cached_initial_textures[index] != null) return;
            string initials = get_initials (items.get (index));
            var surface = font.render (initials, {40, 40, 40, 255});
            if (surface == null) return;
            var texture = SDL.Video.Texture.create_from_surface (renderer, surface);
            if (texture == null) return;
            texture.query (null, null, out cached_initial_tw[index], out cached_initial_th[index]);
            cached_initial_textures[index] = (owned) texture;
        }

        private string get_initials (string name) {
            var parts = name.split (" ");
            var sb = new StringBuilder ();
            foreach (unowned string part in parts) {
                if (part.length > 0 && sb.len < 2) {
                    sb.append (part.get_char (0).to_string ().up ());
                }
            }
            if (sb.len == 0) {
                return "?";
            }
            return sb.str;
        }

        public bool is_clicked (int mouse_x, int mouse_y, out string? name) {
            for (int i = top_index; i < top_index + visible_items && i < items.size; i++) {
                int row_y = this.rect.y + ((i - top_index) * item_height);
                if (mouse_x >= this.rect.x && mouse_x <= this.rect.x + this.rect.w &&
                    mouse_y >= row_y && mouse_y <= row_y + item_height) {
                    name = items.get (i);
                    this.focused_index = i;
                    return true;
                }
            }
            name = null;
            return false;
        }

        public string? get_focused_item () {
            if (focused_index >= 0 && focused_index < items.size) {
                return items.get (focused_index);
            }
            return null;
        }

        public int get_total_items () {
            return items.size;
        }
    }
}
