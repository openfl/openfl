package scenes;

import openfl.display.CapsStyle;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;

/**
	Miters that are longer than their limit: they are cut off there, and not all the way back to the corner.
**/
class MiterLimits extends Cells
{
	public function new()
	{
		super(3, 1);

		for (miterLimit in [1.2, 2, 3])
		{
			addShape(function(graphics)
			{
				graphics.lineStyle(12, 0x3060A0, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.MITER, miterLimit);
				graphics.moveTo(-22, -36);
				graphics.lineTo(16, -36);
				graphics.lineTo(16, -62);
				graphics.moveTo(-20, 16);
				graphics.lineTo(0, -14);
				graphics.lineTo(20, 16);
				graphics.moveTo(-10, 66);
				graphics.lineTo(0, 32);
				graphics.lineTo(10, 66);
			});
		}
	}
}
