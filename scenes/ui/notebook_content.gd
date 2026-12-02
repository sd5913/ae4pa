extends RefCounted
## Localized notebook prose; exported through the scene preload dependency.
const DATA := {
	"controls": {
		"title": [
			"夜班操作",
			"Night-shift notes"
		],
		"left": [
			[
				"走之前，先记两笔",
				"Before I step outside"
			],
			[
				"左右方向键或 A、D 可以移动。按下 Shift 切换跑步；歇一歇，体力就会恢复。",
				"Move with the arrow keys or A and D. Press Shift to toggle running. Rest to recover stamina."
			],
			[
				"靠近人物或工作点，再按互动键。需要花时间的工作，要按住按键直到完成。",
				"Get close, then use the interaction key. For jobs that take time, keep it held until the work is done."
			]
		],
		"right": [
			[
				"口袋里的小提醒",
				"A few pocket reminders"
			],
			[
				"背包里收着工作证。佩戴最多两张，亮着的那张才是现在的身份。",
				"My bag holds the IDs. I can wear two; the highlighted one is my current identity."
			],
			[
				"接下住客的任务后，先办事，再回去交付。拿到证件，可不等于做完了工作。",
				"After accepting a guest’s task, do the job and return to hand it in. Getting an ID is only the beginning."
			]
		]
	},
	"equipment": {
		"title": [
			"佩戴与任务",
			"IDs and errands"
		],
		"left": [
			[
				"两张在身，其他收好",
				"Two to wear, the rest in my bag"
			],
			[
				"亮框标出当前身份。要换一组证件，就打开背包调整两个装备槽。",
				"The bright frame marks my active identity. To wear a different pair, I swap IDs in my bag."
			],
			[
				"工作证只应付对应的身份检查。它不是万能钥匙，也不能替我完成工作。",
				"An ID helps with its matching identity check. It is no master key, and it cannot do the job for me."
			]
		],
		"right": [
			[
				"别忘了回去",
				"Remember the return trip"
			],
			[
				"照着任务牌办理工作。需要领取的物件、批准的文件，都得真正办妥。",
				"Follow the task card. Collect the requested items and get the paperwork approved for real."
			],
			[
				"办完后，留点时间回原住客处交付。待交付，还不算过关。",
				"Leave time to return to the guest. Ready to hand in is not the same as finished."
			]
		]
	},
	"cards": [
		{
			"id": "SECURITY",
			"title": [
				"保安工作证",
				"Security ID"
			],
			"note": [
				"经过独眼客的开门检查时，记得让保安工作证生效。别戴错了，它可不会睁一只眼闭一只眼。",
				"Before passing an open-eyed inspection, make the security ID active. That guest will not overlook a mismatch."
			],
			"job": [
				"保管柜里的取件权限，也要看当前身份。任务要求的包裹拿到后，记得送回去。",
				"Collection permissions depend on my active identity too. Once I have the requested parcel, I still need to deliver it."
			]
		},
		{
			"id": "CLEANER",
			"title": [
				"保洁工作证",
				"Housekeeping ID"
			],
			"note": [
				"长鼻客闻得很仔细。经过它的开门检查时，要让保洁工作证生效。",
				"The long-nosed guest is very particular. Keep the housekeeping ID active for its open-door inspection."
			],
			"job": [
				"要打扫，先按任务要求备好清洁工具。清理干净之后，还得回去交付。",
				"For cleaning, prepare the tools the task asks for. A clean carpet still needs a proper hand-in."
			]
		},
		{
			"id": "MANAGER",
			"title": [
				"经理工作证",
				"Manager ID"
			],
			"note": [
				"礼帽客很看重手续。经过它的开门检查时，经理工作证可不能戴错。",
				"The guest in the hat cares about procedure. Have the manager ID active for its open-door inspection."
			],
			"job": [
				"需要管理批准时，先让经理身份生效，再到审批处办理。批准和交付是两回事。",
				"For management approval, activate the manager ID before using the approval desk. Approval and delivery are separate steps."
			]
		}
	],
	"monsters": [
		{
			"id": "EYE",
			"name": "独眼客",
			"personality": [
				"多疑，核对得很仔细。",
				"Suspicious; checks every detail."
			],
			"observation": [
				"它只凭眼前生效的身份核验。",
				"It checks the identity I actually have active."
			],
			"tip": [
				"开门检查时使用保安身份，或等门关好再走。任务还要另外办完并交付。",
				"Use the security ID for its open-door check, or wait for it to close."
			]
		},
		{
			"id": "NOSE",
			"name": "长鼻客",
			"personality": [
				"挑剔，对气味和污渍很敏感。",
				"Fussy; sensitive to smells and stains."
			],
			"observation": [
				"证件不会让脏地毯自己变干净。",
				"An ID will not clean a dirty carpet."
			],
			"tip": [
				"开门检查时使用保洁身份。清洁任务要实际打扫，再返回交付。",
				"Use the housekeeping ID for its open-door check. Finish cleaning, then return to deliver."
			]
		},
		{
			"id": "HAT",
			"name": "礼帽客",
			"personality": [
				"客气，却很讲究手续。",
				"Courteous, but strict about procedure."
			],
			"observation": [
				"它要的是办妥的手续。",
				"It wants the paperwork properly handled."
			],
			"tip": [
				"开门检查时使用经理身份。任务审批后，仍须按目标返回回复。",
				"Use the manager ID for its open-door check. Return after completing the paperwork."
			]
		},
		{
			"id": "EAR",
			"name": "大耳客",
			"personality": [
				"敏感，留心走廊里的动静。",
				"Sensitive to movement in the corridor."
			],
			"observation": [
				"它开门时，会注意附近的脚步。",
				"When its door opens, it notices nearby footsteps."
			],
			"tip": [
				"在开门检查范围内停下，等门关好再动。",
				"Stop within its open-door check. Wait for the door to close before moving."
			]
		},
		{
			"id": "CHECKER",
			"name": "门缝客",
			"personality": [
				"冷静，核验得一板一眼。",
				"Calm and methodical in its checks."
			],
			"observation": [
				"在它面前换证，会引来额外核验。",
				"Changing IDs in front of it draws extra scrutiny."
			],
			"tip": [
				"提前准备身份。在开门检查范围内，不要切换或更换佩戴的证件。",
				"Prepare my ID first. Do not switch or replace equipped IDs within its open-door check."
			]
		}
	]
}
