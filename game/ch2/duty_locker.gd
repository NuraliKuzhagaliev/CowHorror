class_name DutyLocker
extends CodeLock
## P4, the duty locker's keypad: the code is an officer's birthday (DDMM). The seed picks the officer,
## the note on the chief's desk gives his initial, the roster board lists the birthdays.


## Host only.
func expected_code() -> String:
	return Ch2Rules.locker_code(SeedService.seed_value)
