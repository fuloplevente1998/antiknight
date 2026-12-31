extends RefCounted
# The daily challenge: one course a day, the same for everyone. The date alone
# picks the stage and the seed, so nothing has to be fetched.

const STAGES := 10

static var active := false
static var day := 0 # The day being played, yyyymmdd; kept past midnight.

static func today() -> int:
    var date := Time.get_date_dict_from_system()
    return date["year"] * 10000 + date["month"] * 100 + date["day"]

# Whole days since 1970, so that neighbours differ by one across months.
static func index_of(date: int) -> int:
    if valid(date) == 0:
        return 0
    @warning_ignore("integer_division")
    var parts := {"year": date / 10000, "month": date / 100 % 100, "day": date % 100}
    @warning_ignore("integer_division")
    return int(Time.get_unix_time_from_datetime_dict(parts)) / 86400

# 0 for anything that is not a date, such as a broken save.
static func valid(date: int) -> int:
    @warning_ignore("integer_division")
    var month := date / 100 % 100
    if date < 19700101 or date > 99991231 or month < 1 or month > 12 or date % 100 < 1 or date % 100 > 31:
        return 0
    return date

static func seed_of(date: int) -> int:
    return date

static func stage_of(date: int) -> int:
    return posmod(index_of(date), STAGES) + 1

static func start(date := today()) -> int:
    active = true
    day = date
    return stage_of(date)

static func stop() -> void:
    active = false

static func text(date: int) -> String:
    @warning_ignore("integer_division")
    return "%d. %02d. %02d." % [date / 10000, date / 100 % 100, date % 100]
