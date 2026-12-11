# Entrelinha / Design package

Start with `contact-sheets/card-en.png` and `contact-sheets/settings-en.png` (paired light/dark reviews). The pt-BR sheets are equivalent. Then read `ENGINEERING-SPEC.md` for tokens, AppKit mapping, interaction behavior, rationale and QA. Individual exports are under `png/{en,pt-BR}/{light,dark}/{card,settings,overlay,menu}/`. `manifest.csv` indexes 88 pairs; every individual state has exact 1x and 2x dimensions. 176 individual PNGs + 8 contact sheets. No app implementation is included.

The screenshots referenced in the brief were not accessible. These are designed mockups from the written requirements, with proxy fonts and vector icons (not native AppKit screenshots); use native assets and live materials in implementation. The engineer should confirm the exact existing rules and app inventory, privacy behavior, and permission/engine configuration before shipping.
