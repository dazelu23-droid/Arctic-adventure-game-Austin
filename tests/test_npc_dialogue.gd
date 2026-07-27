extends GutTest

const NpcDialogueScript = preload("res://scripts/npc_dialogue.gd")

func test_append_and_trim_adds_entry():
	var history = []
	var result = NpcDialogueScript.append_and_trim(history, {"role": "user", "content": "hi"}, 8)
	assert_eq(result.size(), 1, "entry appended")
	assert_eq(result[0], {"role": "user", "content": "hi"}, "entry content preserved")

func test_append_and_trim_keeps_within_max_turns():
	var history = []
	for i in range(20):
		history = NpcDialogueScript.append_and_trim(history, {"role": "user", "content": str(i)}, 8)
	assert_eq(history.size(), 16, "capped at max_turns * 2 entries")
	assert_eq(history[0]["content"], "4", "oldest entries dropped, keeps most recent")

func test_build_system_prompt_includes_persona_and_facts():
	var prompt = NpcDialogueScript.build_system_prompt("You are Nils, the researcher.", "Facts the player has already discovered: radio_tuned.")
	assert_true(prompt.find("Nils") != -1, "persona text included")
	assert_true(prompt.find("radio_tuned") != -1, "facts summary included")
	assert_true(prompt.find("Never mention that you are an AI") != -1, "shared constraint included")
