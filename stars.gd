extends Node2D

class_name StaticStars

@export var star_count: int = 150
@export var min_star_size: float = 1.0
@export var max_star_size: float = 2.5
@export var min_brightness: float = 0.4
@export var max_brightness: float = 1.0
@export var min_blink_speed: float = 0.3
@export var max_blink_speed: float = 1.5
@export var min_distance: float = 30.0  # 星星之间的最小距离

var stars = []
var viewport_size = Vector2.ZERO
var time = 0.0

func _ready():
    z_index = -5
    viewport_size = get_viewport().size
    generate_stars()
    queue_redraw()

func generate_stars():
    randomize()
    stars.clear()
    
    # 使用拒绝采样确保星星之间保持最小距离
    var max_attempts = star_count * 10
    var attempts = 0
    
    while stars.size() < star_count and attempts < max_attempts:
        # 生成随机位置
        var pos = Vector2(
            randf_range(0, viewport_size.x),
            randf_range(0, viewport_size.y)
        )
        
        # 检查是否与现有星星太近
        var too_close = false
        for star in stars:
            if pos.distance_to(star.position) < min_distance:
                too_close = true
                break
        
        if not too_close:
            var star = {
                "position": pos,
                "size": randf_range(min_star_size, max_star_size),
                "base_brightness": randf_range(min_brightness, max_brightness),
                "blink_speed": randf_range(min_blink_speed, max_blink_speed),
                "blink_phase": randf_range(0, 6.28),  # 随机相位
                "color_variation": randf_range(0.85, 1.15)
            }
            stars.append(star)
        
        attempts += 1

func _process(delta):
    time += delta
    queue_redraw()

func _draw():
    for star in stars:
        var pos = star.position
        var size = star.size
        var base_brightness = star.base_brightness
        var blink_speed = star.blink_speed
        var blink_phase = star.blink_phase
        var color_variation = star.color_variation
        
        # 闪烁效果：使用正弦波，相位偏移使闪烁不同步
        var blink = sin(time * blink_speed + blink_phase) * 0.35 + 0.65  # 0.3-1.0范围
        var brightness = base_brightness * blink
        
        # 星星颜色（白色带轻微颜色变化）
        var star_color = Color(
            color_variation,
            color_variation * 0.98,
            color_variation * 0.96,
            brightness
        )
        
        # 绘制星星（小方块）
        var pixel_size = max(1, int(size))
        var pixel_rect = Rect2(
            floor(pos.x - pixel_size/2.0),
            floor(pos.y - pixel_size/2.0),
            pixel_size,
            pixel_size
        )
        
        draw_rect(pixel_rect, star_color, true)
        
        # 轻微的光晕效果
        if pixel_size >= 2:
            var glow_color = star_color * Color(1, 1, 1, 0.15)
            # 十字光晕
            draw_line(
                Vector2(pos.x - pixel_size * 1.5, pos.y),
                Vector2(pos.x + pixel_size * 1.5, pos.y),
                glow_color,
                1
            )
            draw_line(
                Vector2(pos.x, pos.y - pixel_size * 1.5),
                Vector2(pos.x, pos.y + pixel_size * 1.5),
                glow_color,
                1
            )

func _on_window_resized():
    viewport_size = get_viewport().size
    generate_stars()
    queue_redraw()
