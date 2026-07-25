/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2016 Juan Pablo Lozano <libredeb@gmail.com>
 */

using Gst;

namespace Vinyl {
    public class Player : GLib.Object {
        private Gst.Element playbin;
        private bool _is_playing = false;
        private bool pipeline_ready = false;
        private Gee.ArrayList<Library.Track> playlist;
        private int current_track_index = 0;

        public signal void state_changed (bool is_playing);

        private static string path_to_uri (string file_path) {
            try {
                return GLib.Filename.to_uri (file_path, null);
            } catch (GLib.ConvertError e) {
                return "file://" + file_path;
            }
        }

        public Player (Gee.ArrayList<Library.Track> playlist, int start_index) {
            this.playlist = playlist;
            this.current_track_index = start_index;

            Vinyl.ensure_gst ();
            playbin = Gst.ElementFactory.make ("playbin", "playbin");
            var track = playlist.get (start_index);
            playbin.set_property ("uri", path_to_uri (track.file_path));
        }

        /** Keeps the current item when the library list is refreshed (e.g. moved file, new tracks). */
        public void sync_playlist (Gee.ArrayList<Library.Track> new_playlist) {
            if (new_playlist == null || new_playlist.size == 0) {
                return;
            }
            int64 old_id = playlist.get (current_track_index).db_row_id;
            string old_path = playlist.get (current_track_index).file_path;
            playlist = new_playlist;
            current_track_index = 0;
            if (old_id >= 0) {
                for (int i = 0; i < playlist.size; i++) {
                    if (playlist.get (i).db_row_id == old_id) {
                        current_track_index = i;
                        playbin.set_property ("uri", path_to_uri (playlist.get (i).file_path));
                        return;
                    }
                }
            }
            for (int i = 0; i < playlist.size; i++) {
                if (playlist.get (i).file_path == old_path) {
                    current_track_index = i;
                    playbin.set_property ("uri", path_to_uri (playlist.get (i).file_path));
                    return;
                }
            }
            current_track_index = 0;
            playbin.set_property ("uri", path_to_uri (playlist.get (0).file_path));
        }

        public void handle_messages () {
            var bus = playbin.get_bus ();
            Gst.Message message;
            while ((message = bus.pop ()) != null) {
                switch (message.type) {
                    case Gst.MessageType.ERROR:
                        GLib.Error err;
                        string debug;
                        message.parse_error (out err, out debug);
                        stderr.printf ("  Error from GStreamer: %s\n", err.message);
                        stderr.printf ("  Debugging info: %s\n", debug);
                        _is_playing = false;
                        pipeline_ready = false;
                        state_changed (false);
                        break;
                    case Gst.MessageType.EOS:
                        play_next ();
                        break;
                    case Gst.MessageType.STATE_CHANGED:
                        if (message.src == playbin) {
                            Gst.State old_state, new_state, pending;
                            message.parse_state_changed (out old_state, out new_state, out pending);
                            if (new_state == Gst.State.PLAYING) {
                                pipeline_ready = true;
                            }
                        }
                        break;
                    default:
                        break;
                }
            }
        }

        public void play_pause () {
            if (_is_playing) {
                playbin.set_state (Gst.State.PAUSED);
                _is_playing = false;
                state_changed (_is_playing);
            } else {
                play ();
            }
        }

        private void play () {
            playbin.set_state (Gst.State.PLAYING);
            _is_playing = true;
            state_changed (_is_playing);
        }

        public void play_next () {
            if (current_track_index < playlist.size - 1) {
                current_track_index++;
                play_track (current_track_index);
            }
        }

        public void play_previous () {
            if (current_track_index > 0) {
                current_track_index--;
                play_track (current_track_index);
            }
        }

        private void play_track (int index) {
            bool was_playing = _is_playing;
            stop ();
            var track = playlist.get (index);
            playbin.set_property ("uri", path_to_uri (track.file_path));
            if (was_playing) {
                play ();
            }
        }

        public int get_current_track_index () {
            return current_track_index;
        }

        public Library.Track get_current_track () {
            return playlist.get (current_track_index);
        }

        public bool is_playing () {
            return _is_playing;
        }

        public void stop () {
            if (playbin != null) {
                playbin.set_state (Gst.State.NULL);
                pipeline_ready = false;
                if (_is_playing) {
                    _is_playing = false;
                    state_changed (false);
                }
            }
        }

        public int64 get_position () {
            int64 pos = 0;
            if (playbin != null && pipeline_ready) {
                playbin.query_position (Gst.Format.TIME, out pos);
            }
            return pos;
        }

        public int64 get_duration () {
            int64 dur = 0;
            if (playbin != null && pipeline_ready) {
                playbin.query_duration (Gst.Format.TIME, out dur);
            }
            return dur;
        }

        public void seek (int64 position) {
            if (playbin != null && pipeline_ready) {
                playbin.seek_simple (Gst.Format.TIME, Gst.SeekFlags.FLUSH, position);
            }
        }

        public double get_volume () {
            double vol = 0;
            playbin.get ("volume", out vol);
            return vol;
        }

        public void set_volume (double vol) {
            playbin.set ("volume", vol);
        }
    }
}
