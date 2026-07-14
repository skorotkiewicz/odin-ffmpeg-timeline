package main

import "core:fmt"
import tl "timeline"

main :: proc() {
    timeline: tl.Timeline
    tl.init(&timeline)
    defer tl.destroy(&timeline)

    tl.audio_reactive_archive(&timeline)

    // Persistent HUD labels.
    tl.text_literal(&timeline,
        "TEMPORAL SYSTEM / NODE 07",
        0, 176,
        tl.Text_Style{
            x = "66", y = "66", size = 18,
            color = "0x9bdcff", alpha = 0.78,
        },
    )

    tl.text_literal(&timeline,
        "AUDIO-REACTIVE ARCHIVE / LIVE TEMPORAL FEED",
        0, 176,
        tl.Text_Style{
            x = "66", y = "642", size = 16,
            color = "0x9bdcff", alpha = 0.62,
        },
    )

    // Timeline = data. Arbitrary prose lives in text files, avoiding drawtext escaping hell.
    tl.text_file(&timeline, "texts/subtitle.txt", 2, 11,
        tl.Text_Style{x = "(w-text_w)/2", y = "180", size = 28, color = "white", alpha = 0.72})

    tl.text_file(&timeline, "texts/title.txt", 5, 18,
        tl.Text_Style{x = "(w-text_w)/2", y = "240", size = 58, color = "white", alpha = 1})

    tl.text_file(&timeline, "texts/priority.txt", 8, 18,
        tl.Text_Style{x = "(w-text_w)/2", y = "322", size = 22, color = "0x67e8f9", alpha = 0.85})

    tl.text_file(&timeline, "texts/magic.txt", 22, 42,
        tl.Text_Style{x = "(w-text_w)/2", y = "190", size = 38, color = "white", alpha = 1, line_spacing = 14})

    tl.text_file(&timeline, "texts/tuesday.txt", 52, 74,
        tl.Text_Style{x = "(w-text_w)/2", y = "185", size = 42, color = "white", alpha = 1, line_spacing = 16})

    tl.text_file(&timeline, "texts/road.txt", 91, 112,
        tl.Text_Style{x = "(w-text_w)/2", y = "190", size = 40, color = "white", alpha = 1, line_spacing = 16})

    tl.text_file(&timeline, "texts/coffee.txt", 119, 143,
        tl.Text_Style{x = "105", y = "175", size = 31, color = "white", alpha = 1, line_spacing = 20})

    tl.countdown(&timeline, 136, 142, []string{"10", "5", "3", "2", "1"})

    tl.text_file(&timeline, "texts/folded.txt", 145, 164,
        tl.Text_Style{x = "(w-text_w)/2", y = "200", size = 46, color = "white", alpha = 1, line_spacing = 16})

    tl.text_file(&timeline, "texts/final.txt", 165, 176,
        tl.Text_Style{x = "(w-text_w)/2", y = "190", size = 42, color = "white", alpha = 1, line_spacing = 18})

    tl.text_literal(&timeline,
        "THE FUTURE ARRIVES ONE SECOND PER SECOND.",
        168, 174,
        tl.Text_Style{x = "(w-text_w)/2", y = "430", size = 20, color = "0x9bdcff", alpha = 0.82},
    )

    tl.text_literal(&timeline,
        "MOSTLY.",
        173, 176,
        tl.Text_Style{x = "(w-text_w)/2", y = "475", size = 26, color = "white", alpha = 1},
    )

    duration := 176.0

    ok := tl.render(
        &timeline,
        "song.m4a",
        "output.mp4",
        duration,
        tl.Render_Options{
            ffmpeg        = "ffmpeg",
            filter_path   = "filter_complex.txt",
            video_codec   = "libx264",
            audio_codec   = "aac",
            preset        = "medium",
            crf           = 20,
            audio_bitrate = "192k",
            shortest      = true,
        },
    )

    if !ok {
        fmt.eprintln("render failed")
        return
    }

    fmt.println("rendered output.mp4")
}
