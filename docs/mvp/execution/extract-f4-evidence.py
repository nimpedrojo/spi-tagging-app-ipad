"""Package the named SoccerTag screenshots and JSON examples from xcresult attachments."""

import argparse
import json
from pathlib import Path
import re
import shutil
import struct
import zipfile


SCREENS = {
    "01-inicio": "Inicio",
    "02-configuracion": "Configuración",
    "03-nuevo-partido": "Nuevo partido",
    "04-directo": "Captura en directo",
    "05-selector-campo": "Selector de campo",
    "06-sustitucion": "Sustitución",
    "07-cronologia": "Cronología",
    "08-editor": "Editor de evento",
    "09-detalle": "Detalle del partido",
    "10-exportacion": "Exportación",
}
DEVICES = {"iphone": ("iPhone 17", "Vertical"), "ipad": ("iPad Air 11 pulgadas (M4)", "Horizontal")}


def attachments(directory):
    groups = json.loads((directory / "manifest.json").read_text())
    for group in groups:
        for item in group["attachments"]:
            yield item["suggestedHumanReadableName"], directory / item["exportedFileName"]


def dimensions(file):
    data = file.read_bytes()[:24]
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"El archivo no es PNG: {file.name}")
    return struct.unpack(">II", data[16:24])


def package(visual, examples, output):
    images = {}
    for name, file in attachments(visual):
        match = re.match(r"^F4-(iphone|ipad)-(\d\d-[a-z-]+)", name)
        if match and match[2] in SCREENS:
            images[(match[1], match[2])] = file
    expected = {(device, screen) for device in DEVICES for screen in SCREENS}
    if set(images) != expected:
        raise ValueError(f"Faltan capturas: {sorted(expected - set(images))}")

    output.mkdir(parents=True, exist_ok=True)
    index = ["# SoccerTag F4 · Capturas de simulador", "",
             "Datos sintéticos. Capturas reales de la app en iOS 27.2.", "",
             "| Pantalla | Dispositivo | Orientación | Archivo |", "| --- | --- | --- | --- |"]
    paths = []
    for screen, title in SCREENS.items():
        for device, (model, orientation) in DEVICES.items():
            source = images[device, screen]
            width, height = dimensions(source)
            if (width > height) != (device == "ipad"):
                raise ValueError(f"Orientación incorrecta: {device}/{screen} {width}×{height}")
            file = output / f"{device}-{screen}.png"
            shutil.copyfile(source, file)
            paths.append(file)
            index.append(f"| {title} | {model} | {orientation} | [{file.name}]({file.name}) · {width}×{height} |")
    readme = output / "README.md"
    readme.write_text("\n".join(index) + "\n")
    archive_path = output.parent / "soccertag-f4-capturas.zip"
    with zipfile.ZipFile(archive_path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        for path in [readme, *paths]:
            archive.write(path, path.name)

    documents = {}
    for name, file in attachments(examples):
        match = re.match(r"^soccertag-(v1|legacy)-example", name)
        if match:
            json.loads(file.read_bytes())
            documents[match[1]] = file
    if set(documents) != {"v1", "legacy"}:
        raise ValueError("Faltan ejemplos JSON de XCTest")
    for kind, file in documents.items():
        shutil.copyfile(file, output.parent / f"soccertag-{kind}-example.json")
    print(f"{len(images)} capturas, 2 ejemplos y {archive_path.name}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("visual", type=Path, help="Directorio de attachments del recorrido de capturas")
    parser.add_argument("examples", type=Path, help="Directorio de attachments de los ejemplos JSON")
    parser.add_argument("output", type=Path, help="Directorio para las capturas e índice")
    args = parser.parse_args()
    package(args.visual, args.examples, args.output)
