"""
Writes AnatomyPartResource .tres files into resources/anatomy_parts/.
Called by anatomy_generator.py --export, or directly.

Usage:
    python tools/export_to_godot.py
"""
import os
import pathlib

SCRIPT_DIR = pathlib.Path(__file__).parent
REPO_ROOT  = SCRIPT_DIR.parent
OUTPUT_DIR = REPO_ROOT / "resources" / "anatomy_parts"

TRES_TEMPLATE = """\
[gd_resource type="Resource" script_class="AnatomyPartResource" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/creature/anatomy_part_resource.gd" id="1_apr"]

[resource]
script = ExtResource("1_apr")
display_name = {display_name!r}
move_slot = {move_slot}
buff_value = {buff_value}
description = {description!r}
"""

DESCRIPTIONS = {
    "mandibles":           "Reinforced cutting jaws. Amplifies Bite damage and armor-pierce.",
    "jaw_muscle":          "Overdeveloped bite musculature. Stacks well with Mandibles.",
    "raptorial_forelimbs": "Spined grasping forelegs. Extends Grapple stagger duration and hold strength.",
    "extra_limb_pairs":    "Additional leg segments distribute grip force. Stacks with Raptorial Forelimbs.",
    "wings":               "Flight wings. Fly becomes repositioning evasion — vertical escape.",
    "spring_hindlegs":     "Coiled hindleg springs. Fly becomes a burst gap-close leap.",
    "venom_gland":         "Classic neurotoxin production. Sting delivers a strong DoT poison.",
    "secretory_glands":    "Contact-toxin secretion. Sting applies a corrosive debuff.",
    "carapace_thickness":  "Layered exoskeleton plating. Increases Curl heal cap and damage reduction.",
    "carapace_density":    "Dense mineral deposit in shell. Stacks with Carapace Thickness.",
}


def export_all(anatomy_parts: dict) -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    for key, data in anatomy_parts.items():
        content = TRES_TEMPLATE.format(
            display_name=data["display_name"],
            move_slot=data["move_slot"],
            buff_value=data["buff_value"],
            description=DESCRIPTIONS.get(key, ""),
        )
        out_path = OUTPUT_DIR / f"{key}.tres"
        out_path.write_text(content, encoding="utf-8")
        print(f"  Written: {out_path.name}")


if __name__ == "__main__":
    from anatomy_generator import ANATOMY_PARTS
    export_all(ANATOMY_PARTS)
