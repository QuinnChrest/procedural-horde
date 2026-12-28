extends GutTest


func test_same_day_gives_the_same_seed_and_other_days_differ() -> void:
	assert_eq(Daily.seed_for("2027-01-01"), Daily.seed_for("2027-01-01"))
	assert_ne(Daily.seed_for("2027-01-01"), Daily.seed_for("2027-01-02"))


func test_generator_version_changes_the_seed() -> void:
	assert_ne(Daily.seed_for("2027-01-01", 1), Daily.seed_for("2027-01-01", 2))


## Checked against the published FNV-1a 64-bit test vector for "a".
func test_hash_is_standard_fnv1a() -> void:
	assert_eq("%x" % (Daily._fnv1a("a") >> 32 & 0xffffffff), "af63dc4c")
	assert_eq("%x" % (Daily._fnv1a("a") & 0xffffffff), "8601ec8c")


func test_countdown_is_within_a_day() -> void:
	assert_between(Daily.seconds_until_next(), 1, 86400)
