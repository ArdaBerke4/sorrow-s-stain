shader_type canvas_item;

uniform float wind_speed : hint_range(0.5, 8.0) = 2.4;
uniform float wind_strength : hint_range(0.0, 20.0) = 3.2;
uniform float wind_phase : hint_range(0.0, 6.283) = 0.0;
uniform float bend_amount : hint_range(-28.0, 28.0) = 0.0;
uniform float squash_amount : hint_range(0.0, 0.45) = 0.0;

void vertex() {
	// UV.y = 0 at top tips, UV.y = 1 at bottom roots -> roots stay 100% pinned to ground!
	float flex = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.65);

	// Natural organic mountain wind sway (gentle right lean + subtle wave)
	float wave = sin(TIME * wind_speed + wind_phase) * 0.65
		+ sin(TIME * (wind_speed * 2.1) + wind_phase * 1.7) * 0.35;
	float sway_x = (wave * wind_strength) + (wind_strength * 0.35);

	// Real-time player push / slide bend + slight vertical compression as blades fold over
	float total_x = (sway_x + bend_amount) * flex;
	float drop_y = (abs(bend_amount) * 0.22 + squash_amount * 14.0) * flex;

	VERTEX.x += total_x;
	VERTEX.y += drop_y;
}
