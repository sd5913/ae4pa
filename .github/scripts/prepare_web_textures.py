"""Use lossy imports for large PNGs in the Web build checkout."""

from pathlib import Path


def main():
    updated = 0
    for metadata in Path("assets").rglob("*.png.import"):
        image = metadata.with_suffix("")
        if not image.is_file() or image.stat().st_size < 512 * 1024:
            continue

        settings = metadata.read_text(encoding="utf-8")
        if 'importer="texture"\n' not in settings or "compress/mode=0\n" not in settings:
            continue

        settings = settings.replace("compress/mode=0\n", "compress/mode=1\n")
        settings = settings.replace("compress/lossy_quality=0.7\n", "compress/lossy_quality=0.8\n")
        metadata.write_text(settings, encoding="utf-8")
        updated += 1

    print(f"Prepared {updated} large PNG textures for the Web export.")


if __name__ == "__main__":
    main()
