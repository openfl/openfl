package scenes;

import openfl.display.Bitmap;
import openfl.display.BlendMode;
import openfl.display.Shape;
import openfl.display.Sprite;

/**
	The alpha of containers: each child fades by itself, so overlapping ones shine through, unless the container is a layer.
**/
class ContainerAlpha extends Cells
{
	public function new()
	{
		super(2, 2);

		var background = new Bitmap(Photo.create(Scenes.WIDTH, 40));
		background.y = 55;
		addChild(background);

		add(createPair(0.5));

		var nested = new Sprite();
		nested.alpha = 0.7;
		nested.addChild(createPair(0.7));
		add(nested);

		var layer = createPair(0.5);
		layer.blendMode = BlendMode.LAYER;
		add(layer);

		// Children that aren't seen, and one that is in front of the other
		var hidden = createPair(1);
		hidden.getChildAt(0).alpha = 0;
		hidden.getChildAt(2).visible = false;
		hidden.setChildIndex(hidden.getChildAt(3), 1);
		add(hidden);
	}

	private static function createPair(alpha:Float):Sprite
	{
		var sprite = new Sprite();
		sprite.alpha = alpha;
		var colors = [0xE03030, 0x3060E0, 0x20A040, 0xF0C030];
		for (i in 0...colors.length)
		{
			var shape = new Shape();
			shape.graphics.beginFill(colors[i]);
			shape.graphics.drawRect(-24 + i * 10, -26 + i * 10, 24, 24);
			sprite.addChild(shape);
		}
		return sprite;
	}
}
