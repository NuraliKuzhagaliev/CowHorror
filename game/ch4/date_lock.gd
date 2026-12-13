class_name DateLock
extends CodeLock
## P9, the desk closet: a date typed as DDMM. Which date is right comes from the seed (Ch4Rules).


func expected_code() -> String:
	return Ch4Rules.date_code(SeedService.seed_value)
