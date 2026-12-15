"""Match Raid Tools' boss abilities to BigWigs' Forever modules, so every + row is a key BigWigs fires.

Reads a checkout of https://github.com/BigWigsMods/BigWigs_Forever and rewrites each boss's
`abilities` in NaowhForever_RaidTools/Data/Raids.lua (matched by encounter ID) to the spell keys its
module uses: its options in their order, then any other key it sends a bar or message for. Keys it
only sends a message or cast bar for (no BigWigs_Timer) go in `messageOnly`, so a reminder made on
one starts as a message reminder. Named keys ("stages", "adds", "berserk") are typed into the
editor's BigWigs Key instead. A fight whose module enables on more than one NPC lists them all in `npcs`,
so Only While Tanking the Boss and cast reminders know a second boss or mount; ADDS are left out, since a
module also enables on adds a tank holds. A boss with no module, or a module with no
keys, keeps what it has.

Usage: python Tools/build/raid_abilities.py <BigWigs_Forever checkout> [--check]
--check changes nothing and exits 1 when Raids.lua differs from the modules.
"""
import argparse
import glob
import os
import re
import sys

RAIDS = "NaowhForever_RaidTools/Data/Raids.lua"
KEY = r"(-?\d+|\"[^\"]+\")"
# Calls that send BigWigs_Timer, the ones a bar reminder fires on (CastBar sends BigWigs_CastTimer).
TIMER_CALLS = re.compile(r":(?:CDBar|Bar)\(\s*" + KEY)
MESSAGE_CALLS = re.compile(r":(?:Message|TargetMessage|PersonalMessage|StackMessage|CastBar)\(\s*" + KEY)
ADDS = {12129}  # Onyxian Warder
ENABLE_MOBS = re.compile(r"RegisterEnableMob\(([\d,\s]+)\)")
BOSS_LINE = re.compile(r"^(\s*\{ name = .*?encounter = (\d+), abilities = \{)([^}]*)(\}.*)$")


def strip_comments(source):
    lines = []
    for line in source.splitlines():
        code = line.split("--", 1)[0] if "--" in line else line
        lines.append(code)
    return "\n".join(lines)


def numeric(keys):
    out = []
    for key in keys:
        if re.fullmatch(r"-?\d+", key) and int(key) not in out:
            out.append(int(key))
    return out


def read_module(path):
    code = strip_comments(open(path, encoding="utf-8").read())
    found = re.search(r"SetEncounterID\((\d+)\)", code)
    if not found:
        return None
    options = re.search(r"function mod:GetOptions\(\)\s*return \{(.*?)\n\t\}", code, re.S)
    keys = []
    if options:
        for line in options.group(1).splitlines():
            key = re.match(r"\s*\{?\s*" + KEY, line)
            if key:
                keys.append(key.group(1))
    timers = numeric(TIMER_CALLS.findall(code))
    messages = numeric(MESSAGE_CALLS.findall(code))
    abilities = [k for k in numeric(keys) if k in timers or k in messages]
    abilities += [k for k in timers + messages if k not in abilities]
    mobs = re.search(ENABLE_MOBS, code)
    npcs = [int(n) for n in mobs.group(1).split(",") if int(n) not in ADDS] if mobs else []
    return int(found.group(1)), abilities, [k for k in abilities if k not in timers], npcs


def lua_list(keys):
    return "{ " + ", ".join(str(k) for k in keys) + " }" if keys else "{}"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("bigwigs")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    modules = {}
    for path in sorted(glob.glob(os.path.join(args.bigwigs, "*", "*.lua"))):
        read = read_module(path)
        if read and read[1]:
            modules[read[0]] = read
    if not modules:
        sys.exit("no BigWigs_Forever modules found in " + args.bigwigs)

    raw = open(RAIDS, "rb").read().decode("utf-8")
    newline = "\r\n" if "\r\n" in raw else "\n"
    out, changed = [], []
    for line in raw.split(newline):
        boss = BOSS_LINE.match(line)
        if boss and int(boss.group(2)) in modules:
            _, abilities, message_only, npcs = modules[int(boss.group(2))]
            new = boss.group(1)[: -len("abilities = {")] + "abilities = " + lua_list(abilities)
            if message_only:
                new += ", messageOnly = " + lua_list(message_only)
            if len(npcs) > 1:
                new += ", npcs = " + lua_list(npcs)
            new += " },"
            if new != line:
                changed.append(re.search(r'name = "([^"]+)"', line).group(1))
            line = new
        out.append(line)
    if args.check:
        print("\n".join(changed) if changed else "Raids.lua matches BigWigs_Forever")
        sys.exit(1 if changed else 0)
    open(RAIDS, "wb").write(newline.join(out).encode("utf-8"))
    print(("updated: " + ", ".join(changed)) if changed else "Raids.lua already matches BigWigs_Forever")


if __name__ == "__main__":
    main()
