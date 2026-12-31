package scenes;

import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.filters.GlowFilter;

/**
	Buttons show their first state while no mouse is over them, and never what they are hit by.
**/
class Buttons extends Cells
{
	public function new()
	{
		super(3, 2);

		add(createButton());

		var turned = createButton();
		turned.rotation = -20;
		turned.scaleX = 0.7;
		add(turned);

		var faded = createButton();
		faded.alpha = 0.5;
		add(faded);

		var disabled = createButton();
		disabled.enabled = false;
		add(disabled);

		var glowing = createButton();
		glowing.filters = [new GlowFilter(0xFF8000, 1, 6, 6, 2, 3)];
		add(glowing);

		// The state may be changed, and may be turned by itself
		var changed = createButton();
		var state = createState(0xC0A020);
		state.rotation = 90;
		changed.upState = state;
		add(changed);
	}

	private static function createButton():SimpleButton
	{
		return new SimpleButton(createState(0x3070C0), createState(0xFF0000), createState(0x00FF00), createState(0x000000));
	}

	private static function createState(color:Int):Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(color);
		sprite.graphics.drawRoundRect(-24, -14, 48, 28, 14, 14);
		var shape = new Shape();
		shape.graphics.beginFill(0xFFFFFF);
		shape.graphics.moveTo(-6, -7);
		shape.graphics.lineTo(8, 0);
		shape.graphics.lineTo(-6, 7);
		sprite.addChild(shape);
		return sprite;
	}
}
