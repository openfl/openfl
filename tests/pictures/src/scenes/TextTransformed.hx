package scenes;

import openfl.display.Shape;
import openfl.filters.DropShadowFilter;
import openfl.geom.ColorTransform;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;

/**
	Text that is turned, scaled, faded, colored, filtered and masked.
**/
class TextTransformed extends Cells
{
	public function new()
	{
		super(3, 2);

		var field = addField("Turned", 16);
		field.rotation = 30;

		field = addField("Wide", 12);
		field.scaleX = 2;
		field.scaleY = 1.5;

		field = addField("Faded", 18);
		field.alpha = 0.4;

		field = addField("Red", 24);
		field.transform.colorTransform = new ColorTransform(1, 1, 1, 1, 200, 0, 0, 0);

		field = addField("Shadow", 15);
		field.filters = [new DropShadowFilter(3, 45, 0x2040C0, 1, 2, 2, 1, 3)];

		field = addField("Masked", 16);
		var mask = new Shape();
		mask.graphics.beginFill(0x000000);
		mask.graphics.drawRect(134, 100, 60, 11);
		addChild(mask);
		field.mask = mask;
	}

	private function addField(text:String, size:Int):TextField
	{
		var field = new TextField();
		field.defaultTextFormat = new TextFormat(NotoSans.getName(), size, 0x202020);
		field.embedFonts = true;
		field.selectable = false;
		field.autoSize = TextFieldAutoSize.LEFT;
		field.text = text;
		add(field);
		field.x -= 28;
		field.y -= 14;
		return field;
	}
}
