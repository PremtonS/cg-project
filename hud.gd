extends CanvasLayer

@onready var rank_label = $StyleMeter/Rank
@onready var meter_bar = $StyleMeter/Meter
@onready var combo_label = $StyleMeter/Combo
@onready var score_label = $StyleMeter/Score

func _ready():
	meter_bar.max_value = 100.0
	rank_label.text = "D"
	Style.changed.connect(_on_style_changed)
	Style.rank_changed.connect(_on_rank_changed)

func _on_style_changed(score, combo, mult, meter, _rank_index):
	meter_bar.value = meter
	score_label.text = str(score)
	combo_label.text = ("%d hits  x%.1f" % [combo, mult]) if combo > 0 else ""

func _on_rank_changed(letter):
	rank_label.text = letter
	rank_label.pivot_offset = rank_label.size / 2.0
	rank_label.scale = Vector2(1.6, 1.6)
	var tw := create_tween()
	tw.tween_property(rank_label, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
