package scenes;

import openfl.display.CapsStyle;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;

/**
	Lines of objects that are scaled in one direction, with each scale mode.
**/
class LineScaleModes extends Cells
{
	public function new()
	{
		super(4, 2);

		var modes = [LineScaleMode.NORMAL, LineScaleMode.NONE, LineScaleMode.HORIZONTAL, LineScaleMode.VERTICAL];

		for (isWide in [true, false])
		{
			for (mode in modes)
			{
				var shape = addShape(function(graphics)
				{
					graphics.lineStyle(4, 0x304050, 1, false, mode, CapsStyle.NONE, JointStyle.MITER);
					graphics.beginFill(0xA0D0F0);
					graphics.drawRect(isWide ? -6 : -16, isWide ? -26 : -10, isWide ? 12 : 32, isWide ? 52 : 20);
					graphics.endFill();
					graphics.moveTo(isWide ? -6 : -16, isWide ? -26 : -10);
					graphics.lineTo(isWide ? 6 : 16, isWide ? 26 : 10);
				});
				if (isWide) shape.scaleX = 2.5; else shape.scaleY = 2.5;
			}
		}
	}
}
