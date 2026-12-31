package scenes;

import openfl.display.CapsStyle;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.geom.Matrix;

/**
	Lines with a bitmap that is not repeated: beyond the bitmap its edges go on.
**/
class LineBitmapEdges extends Cells
{
	public function new()
	{
		super(3, 1);

		addLines(new Matrix(1, 0, 0, 1, -8, -8), false);
		addLines(new Matrix(2, 0, 0, 2, -28, -60), false);
		addLines(new Matrix(1.5, 1, -1, 1.5, 0, -20), true);
	}

	private function addLines(matrix:Matrix, smooth:Bool):Void
	{
		addShape(function(graphics)
		{
			graphics.lineStyle(12, 0, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.MITER);
			graphics.lineBitmapStyle(Photo.create(16, 16), matrix, false, smooth);
			graphics.drawRect(-22, -56, 44, 60);
			graphics.moveTo(-28, 60);
			graphics.lineTo(28, 20);
		});
	}
}
