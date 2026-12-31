class_name StageLayouts
extends RefCounted

# Long-stage layout definitions for the #9 generator rebuild.
#
# Data only: for every stage this fixes the target length the runtime
# SegmentBuilder is called with, and how the per-stage dressing seed is
# derived. Building still goes through SegmentBuilder.build_segments();
# nothing here creates nodes or changes current gameplay.
#
# Lengths follow the #9 band (700-1300 m) as a rising arc across the
# campaign: the courtyard opener sits in the documented 700-800 m
# Stage 1 blockout range, the throne-guard finale takes the 1300 m cap.
# Every length is a whole number of 25 m segments.
#
# Seed strategy: seeds only ever vary scenery (SegmentBuilder keeps
# gameplay placements seed-independent), so a stage's shipped dressing
# is stable by default, and a run seed can re-dress every stage without
# ever moving an enemy or a hazard. Stage seeds are strided so two
# stages never share a dressing stream.
#
# Density profiles per stage third are deliberately NOT defined here:
# SegmentBuilder mirrors the authored placements exactly and exposes
# no density hook. Variable encounter/hazard density belongs to the
# encounter director slice of #9, not to this definition table.

const SegmentBuilderScript = preload("res://scripts/segment_builder.gd")

const MIN_LENGTH := 700.0
const MAX_LENGTH := 1300.0
const BASE_SEED := 4099
const SEED_STRIDE := 7919
const RUN_SEED_STRIDE := 104729

# Index 0 is stage 1, aligned with StageGenerator.STAGES.
const LAYOUTS := [
    {"length": 750.0}, # 1 VARUDVAR - 30 segments
    {"length": 800.0}, # 2 A KIRALYI KERTEK - 32 segments
    {"length": 850.0}, # 3 SAS-SZIRT - 34 segments
    {"length": 900.0}, # 4 DERMEDT BASTYA - 36 segments
    {"length": 950.0}, # 5 VASKOHO - 38 segments
    {"length": 1000.0}, # 6 SZELMALOM-VOLGY - 40 segments
    {"length": 1050.0}, # 7 AZ ELFELEDETT KATAKOMBAK - 42 segments
    {"length": 1100.0}, # 8 ARNYEKSZURDOK - 44 segments
    {"length": 1200.0}, # 9 FEKETEERDO ERODJE - 48 segments
    {"length": 1300.0}, # 10 A KORONA CITADELLAJA - 52 segments
    {"length": 1300.0}, # 11 VIHARKIKOTO
    {"length": 1300.0}, # 12 HOMOKVAROS
    {"length": 1300.0}, # 13 KRISTALYBANYA
    {"length": 1300.0}, # 14 LAPVILAG
    {"length": 1300.0}, # 15 FELHOVAR
]


static func layout_for(number: int) -> Dictionary:
    return LAYOUTS[number - 1]


static func target_length(number: int) -> float:
    return float(LAYOUTS[number - 1]["length"])


static func segment_count(number: int) -> int:
    return SegmentBuilderScript.segment_count(number, target_length(number))


static func stage_seed(number: int, run_seed: int = 0) -> int:
    return BASE_SEED + (number - 1) * SEED_STRIDE + run_seed * RUN_SEED_STRIDE


static func build_segments(number: int, run_seed: int = 0, difficulty: int = 0) -> Array:
    return SegmentBuilderScript.build_segments(number, stage_seed(number, run_seed), difficulty, target_length(number))
