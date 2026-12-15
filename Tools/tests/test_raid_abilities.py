"""Tests for Tools/build/raid_abilities.py: a BigWigs_Forever module read into the spell keys Raid Tools
lists for its boss. Offline, made-up module. From the repo root:

    python -m unittest discover -s Tools/tests
"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import paths  # noqa: E402,F401
import raid_abilities  # noqa: E402

MODULE = """
local mod, CL = BigWigs:NewBoss("Test Boss", 3052)
mod:RegisterEnableMob(257638, 250071) -- Rider, Mount
mod:SetEncounterID(3491)
function mod:GetOptions()
\treturn {
\t\t"stages",
\t\t{111, "TANK_HEALER"}, -- Slam
\t\t222, -- Toss
\t\t{333, "CASTBAR"}, -- Squall
\t\t--444, -- Pools
\t}
end
function mod:OnEncounterStart()
\tself:CDBar(111, 8)
\tself:Bar(222, 15)
\t--self:Bar(444, 20)
\tself:Bar(555, 10)
end
function mod:Squall()
\tself:Message(333, "cyan")
\tself:CastBar(333, 10)
\tself:Message("stages", "cyan")
end
"""


class RaidAbilities(unittest.TestCase):
    def read(self, text):
        with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False, encoding="utf-8") as f:
            f.write(text)
        return raid_abilities.read_module(f.name)

    def test_options_first_then_other_keys_it_fires(self):
        encounter, abilities, _, _ = self.read(MODULE)
        self.assertEqual(encounter, 3491)
        self.assertEqual(abilities, [111, 222, 333, 555])

    def test_a_key_with_no_timer_bar_is_message_only(self):
        _, _, message_only, _ = self.read(MODULE)
        self.assertEqual(message_only, [333])

    def test_commented_out_keys_and_named_keys_are_left_out(self):
        _, abilities, _, _ = self.read(MODULE)
        self.assertNotIn(444, abilities)
        self.assertTrue(all(isinstance(k, int) for k in abilities))

    def test_every_npc_the_module_enables_on(self):
        _, _, _, npcs = self.read(MODULE)
        self.assertEqual(npcs, [257638, 250071])


if __name__ == "__main__":
    unittest.main()
