package scenes;

import openfl.display.CapsStyle;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;

/**
	How lines meet: each style of joints, and the corners of closed paths.
**/
class LineJoints extends Cells
{
	public function new()
	{
		super(3, 2);

		addCorners(JointStyle.MITER, 10);
		addCorners(JointStyle.ROUND, 3);
		addCorners(JointStyle.BEVEL, 3);

		addShape(function(graphics)
		{
			graphics.lineStyle(8, 0x405060, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.MITER);
			graphics.beginFill(0xF0D080);
			graphics.drawRect(-22, -26, 44, 20);
			graphics.moveTo(-22, 28);
			graphics.lineTo(0, 6);
			graphics.lineTo(22, 28);
			graphics.lineTo(-22, 28);
			graphics.endFill();
		});

		addShape(function(graphics)
		{
			graphics.lineStyle(8, 0x208060, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.ROUND);
			graphics.drawRect(-22, -26, 44, 20);
			graphics.lineStyle(8, 0x206080, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.BEVEL);
			graphics.drawRect(-22, 8, 44, 20);
		});

		// It comes back to where it began, but nothing closes it
		addShape(function(graphics)
		{
			graphics.lineStyle(8, 0xA04040, 0.5, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.MITER);
			graphics.moveTo(-18, -18);
			graphics.lineTo(18, -18);
			graphics.lineTo(18, 18);
			graphics.lineTo(-18, 18);
			graphics.lineTo(-18, -18);
		});
	}

	private function addCorners(style:JointStyle, miterLimit:Float):Void
	{
		addShape(function(graphics)
		{
			graphics.lineStyle(9, 0x3060A0, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE, style, miterLimit);
			graphics.moveTo(-22, -10);
			graphics.lineTo(-2, -10);
			graphics.lineTo(-2, -28);
			graphics.moveTo(8, 0);
			graphics.lineTo(16, -26);
			graphics.lineTo(24, 0);
			graphics.moveTo(-22, 26);
			graphics.lineTo(0, 10);
			graphics.lineTo(22, 26);
		});
	}
}
