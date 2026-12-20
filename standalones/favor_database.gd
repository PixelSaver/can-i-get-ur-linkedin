class_name FavorDatabase
extends RefCounted

const COFFEE: Favor = preload("res://assets/favors/coffee.tres")
const WATER: Favor = preload("res://assets/favors/water.tres")
const PRINT_REPORT: Favor = preload("res://assets/favors/print_report.tres")
const MISSING_BADGE: Favor = preload("res://assets/favors/missing_badge.tres")
const CONFIDENTIAL_LETTER: Favor = preload("res://assets/favors/confidential_letter.tres")
const ANGER_COWORKER: Favor = preload("res://assets/favors/anger_coworker.tres")
const PEACE_OFFERING: Favor = preload("res://assets/favors/peace_offering.tres")
# const COVER_SHIFT: Favor = preload("res://assets/favors/cover_shift.tres")
const BORROW_BOOK: Favor = preload("res://assets/favors/borrow_book.tres")
# const SURPRISE_PARTY: Favor = preload("res://assets/favors/surprise_party.tres")
const GET_SIGNATURE: Favor = preload("res://assets/favors/get_signature.tres")
const REPAIR_PRINTER: Favor = preload("res://assets/favors/repair_printer.tres")
const WHITEBOARD: Favor = preload("res://assets/favors/whiteboard.tres")


static func generate_favors(p: Personality) -> Array[Favor]:
	var favors: Array[Favor] = []

	var stdv := 0.5
	favors.append(COFFEE)
	favors.append(WATER)
	if randfn(0., stdv) + p.busyness >= 0.55:
		favors.append(PRINT_REPORT)
		# favors.append(COVER_SHIFT)
	if randfn(0., stdv) + p.busyness >= 0.55:
		favors.append(WHITEBOARD)
	if randfn(0., stdv) + p.impulsiveness >= 0.55:
		favors.append(MISSING_BADGE)
		favors.append(CONFIDENTIAL_LETTER)
	if randfn(0., stdv) + p.jealousy >= 0.6:
		favors.append(ANGER_COWORKER)
	if randfn(0., stdv) + p.agreeableness >= 0.6:
		favors.append(PEACE_OFFERING)
	# if randfn(0., stdv) + p.extraversion >= 0.6:
	# favors.append(SURPRISE_PARTY)
	if randfn(0., stdv) + p.extraversion <= 0.4:
		favors.append(BORROW_BOOK)
		favors.append(GET_SIGNATURE)
	if randfn(0., stdv) + p.agreeableness <= 0.4:
		favors.append(REPAIR_PRINTER)
	return favors
