extends GutTest

func test_every_realm_has_an_ordered_eight_chamber_route() -> void:
	for realm in Campaign.REALMS.size():
		for slot in 8:
			var id:=realm*8+slot+1
			var data:=Campaign.level(id)
			assert_eq(int(data.id),id)
			assert_eq(int(data.realm),realm)
			assert_false(String(data.title).is_empty())

func test_campaign_includes_all_traversal_trials() -> void:
	var forms: Dictionary={}
	for id in range(1,65):
		forms[Campaign.level(id).trial]=true
	for trial in ["standard","swim","press","timer","flight"]:
		assert_true(forms.has(trial))
