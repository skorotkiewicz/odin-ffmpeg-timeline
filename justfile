set shell := ["bash", "-uc"]

odin := "~/odin-dev/odin"

run:
    {{odin}} run .

build:
    {{odin}} build . -out:timeline-video

filter:
    @echo "Run the program; it writes filter_complex.txt before rendering."
