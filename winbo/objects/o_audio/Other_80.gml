/// Audio Playback Ended. Release the voice and its multiplier together
/// before menu previews or the next track can reuse the channel.
var _voice = async_load[? "sound_id"];
if (_voice == ui_cue) ui_cue = noone;
for (var _i = 0; _i < AudioChannel.SIZE; ++_i) {
    audio_sound_channel_remove(_i, _voice);
}
