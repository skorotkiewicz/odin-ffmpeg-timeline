package timeline

import "core:fmt"
import "core:os"
import "core:strings"

Config :: struct {
    width:      int,
    height:     int,
    fps:        int,
    background: string,
    font:       string,
}

Text_Style :: struct {
    x:            string,
    y:            string,
    size:         int,
    color:        string,
    alpha:        f64,
    line_spacing: int,
}

Timeline :: struct {
    config:    Config,
    graph:     strings.Builder,
    started:   bool,
    finalized: bool,
}

Render_Options :: struct {
    ffmpeg:      string,
    filter_path: string,
    video_codec: string,
    audio_codec: string,
    preset:      string,
    crf:         int,
    audio_bitrate: string,
    shortest:    bool,
}

default_config :: proc() -> Config {
    return Config{
        width      = 1280,
        height     = 720,
        fps        = 24,
        background = "0x03070d",
        font       = "DejaVu Sans Mono",
    }
}

default_text_style :: proc() -> Text_Style {
    return Text_Style{
        x            = "(w-text_w)/2",
        y            = "190",
        size         = 42,
        color        = "white",
        alpha        = 1.0,
        line_spacing = 16,
    }
}

default_render_options :: proc() -> Render_Options {
    return Render_Options{
        ffmpeg        = "ffmpeg",
        filter_path   = "filter_complex.txt",
        video_codec   = "libx264",
        audio_codec   = "aac",
        preset        = "medium",
        crf           = 20,
        audio_bitrate = "192k",
        shortest      = true,
    }
}

init :: proc(t: ^Timeline, config := default_config()) {
    t.config = config
    t.graph = strings.builder_make()
    t.started = false
    t.finalized = false
}

destroy :: proc(t: ^Timeline) {
    strings.builder_destroy(&t.graph)
    t^ = Timeline{}
}

// audio_reactive_archive starts a two-input graph:
//   input 0 = audio/song
//   input 1 = lavfi color background created by render()
//
// It produces an unlabelled video chain ready for text/effect filters.
audio_reactive_archive :: proc(t: ^Timeline) {
    assert(!t.started, "timeline already started")
    assert(!t.finalized, "timeline already finalized")

    w := t.config.width
    h := t.config.height
    fps := t.config.fps

    spectrum_w := w - 100
    spectrum_h := 300
    wave_w := w - 100
    wave_h := 120

    fmt.sbprintf(&t.graph,
        "[0:a]asplit=3[aout][aspec][awave];\n" +
        "[aspec]showspectrum=s=%dx%d:mode=combined:color=nebulae:scale=log:fscale=log:slide=scroll:fps=%d:opacity=0.9,format=rgba,colorkey=black:0.08:0.15[spec];\n" +
        "[awave]showwaves=s=%dx%d:mode=line:rate=%d:colors=0x67e8f9,format=rgba,colorkey=black:0.08:0.15[wav];\n" +
        "[1:v]format=rgba," +
        "drawgrid=w=80:h=80:t=1:c=0x9bdcff@0.035," +
        "drawbox=x='mod(t*170,%d)':y=34:w=2:h=%d:t=fill:c=0x67e8f9@0.09," +
        "drawbox=x=36:y='34+mod(t*83,%d)':w=%d:h=2:t=fill:c=0x67e8f9@0.07[base];\n" +
        "[base][spec]overlay=x=50:y=210:shortest=1[tmp1];\n" +
        "[tmp1][wav]overlay=x=50:y=520:shortest=1," +
        "drawbox=x=36:y=34:w=%d:h=%d:t=2:c=0x7dd3fc@0.35," +
        "drawbox=x=58:y=54:w=%d:h=%d:t=1:c=0x7dd3fc@0.12",
        spectrum_w, spectrum_h, fps,
        wave_w, wave_h, fps,
        w, h - 68,
        h - 68, w - 72,
        w - 72, h - 68,
        w - 116, h - 108,
    )

    t.started = true
}

// text_file is the preferred API for arbitrary text because FFmpeg escaping for
// inline drawtext values is intentionally horrible. Keep content in a .txt file.
text_file :: proc(
    t: ^Timeline,
    path: string,
    start, end: f64,
    style := default_text_style(),
) {
    assert(t.started, "call audio_reactive_archive() first")
    assert(!t.finalized, "timeline already finalized")
    assert(end > start, "text event end must be greater than start")

    fmt.sbprintf(&t.graph,
        ",\ndrawtext=font='%s':textfile='%s':x=%s:y=%s:fontsize=%d:" +
        "line_spacing=%d:fontcolor=%s@%.3f:enable='between(t,%.3f,%.3f)'",
        t.config.font,
        path,
        style.x,
        style.y,
        style.size,
        style.line_spacing,
        style.color,
        style.alpha,
        start,
        end,
    )
}

// text_literal is convenient for simple machine-safe text such as numbers.
// For punctuation-heavy or user-provided text, use text_file().
text_literal :: proc(
    t: ^Timeline,
    text: string,
    start, end: f64,
    style := default_text_style(),
) {
    assert(t.started, "call audio_reactive_archive() first")
    assert(!t.finalized, "timeline already finalized")
    assert(end > start, "text event end must be greater than start")

    fmt.sbprintf(&t.graph,
        ",\ndrawtext=font='%s':text='%s':x=%s:y=%s:fontsize=%d:" +
        "line_spacing=%d:fontcolor=%s@%.3f:enable='between(t,%.3f,%.3f)'",
        t.config.font,
        text,
        style.x,
        style.y,
        style.size,
        style.line_spacing,
        style.color,
        style.alpha,
        start,
        end,
    )
}

countdown :: proc(
    t: ^Timeline,
    start, end: f64,
    values: []string,
    style := Text_Style{
        x = "(w-text_w)/2",
        y = "245",
        size = 120,
        color = "white",
        alpha = 0.9,
        line_spacing = 0,
    },
) {
    assert(len(values) > 0, "countdown requires at least one value")
    assert(end > start, "countdown end must be greater than start")

    step := (end - start) / f64(len(values))
    for value, i in values {
        item_start := start + f64(i) * step
        item_end := item_start + step
        text_literal(t, value, item_start, item_end, style)
    }
}

raw :: proc(t: ^Timeline, filter: string) {
    assert(t.started, "call audio_reactive_archive() first")
    assert(!t.finalized, "timeline already finalized")
    strings.write_string(&t.graph, ",\n")
    strings.write_string(&t.graph, filter)
}

finish :: proc(
    t: ^Timeline,
    duration: f64,
    fade_in: f64 = 2.0,
    fade_out: f64 = 3.0,
    noise_strength: int = 3,
    vignette_angle: string = "PI/5",
) -> string {
    assert(t.started, "call audio_reactive_archive() first")

    if !t.finalized {
        if noise_strength > 0 {
            fmt.sbprintf(&t.graph, ",\nnoise=alls=%d:allf=t", noise_strength)
        }
        if len(vignette_angle) > 0 {
            fmt.sbprintf(&t.graph, ",\nvignette=%s", vignette_angle)
        }
        if fade_in > 0 {
            fmt.sbprintf(&t.graph, ",\nfade=t=in:st=0:d=%.3f", fade_in)
        }
        if fade_out > 0 && duration > fade_out {
            fmt.sbprintf(&t.graph,
                ",\nfade=t=out:st=%.3f:d=%.3f",
                duration - fade_out,
                fade_out,
            )
        }
        strings.write_string(&t.graph, ",\nformat=yuv420p[vout]\n")
        t.finalized = true
    }

    return strings.to_string(t.graph)
}

write_filter :: proc(t: ^Timeline, path: string, duration: f64) -> os.Error {
    graph := finish(t, duration)
    return os.write_entire_file_from_string(path, graph)
}

render :: proc(
    t: ^Timeline,
    input_audio: string,
    output_video: string,
    duration: f64,
    options := default_render_options(),
) -> bool {
    filter_err := write_filter(t, options.filter_path, duration)
    if filter_err != nil {
        fmt.eprintf("failed to write %s: %v\n", options.filter_path, filter_err)
        return false
    }

    background_input := fmt.aprintf(
        "color=c=%s:s=%dx%d:r=%d",
        t.config.background,
        t.config.width,
        t.config.height,
        t.config.fps,
    )
    defer delete(background_input)

    command := make([dynamic]string, 0, 32)
    defer delete(command)

    append(&command,
        options.ffmpeg,
        "-y",
        "-hide_banner",
        "-loglevel", "warning",
        "-i", input_audio,
        "-f", "lavfi",
        "-i", background_input,
        "-filter_complex_script", options.filter_path,
        "-map", "[vout]",
        "-map", "[aout]",
    )

    if options.shortest {
        append(&command, "-shortest")
    }

    append(&command,
        "-c:v", options.video_codec,
        "-preset", options.preset,
        "-crf", fmt.tprintf("%d", options.crf),
        "-c:a", options.audio_codec,
        "-b:a", options.audio_bitrate,
        "-movflags", "+faststart",
        output_video,
    )

    state, stdout, stderr, exec_err := os.process_exec(
        os.Process_Desc{command = command[:]},
        context.allocator,
    )
    defer delete(stdout)
    defer delete(stderr)

    if len(stdout) > 0 {
        fmt.print(string(stdout))
    }
    if len(stderr) > 0 {
        fmt.eprint(string(stderr))
    }

    if exec_err != nil {
        fmt.eprintf("failed to execute ffmpeg: %v\n", exec_err)
        return false
    }
    if !state.success || state.exit_code != 0 {
        fmt.eprintf("ffmpeg exited with code %d\n", state.exit_code)
        return false
    }

    return true
}
