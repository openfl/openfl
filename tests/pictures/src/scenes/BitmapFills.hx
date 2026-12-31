package scenes;

import openfl.geom.Matrix;

/**
	Bitmaps as fills: repeated or not, turned, enlarged, and smoothed or not.
**/
class BitmapFills extends Cells
{
	public function new()
	{
		super(3, 2);

		addFill(new Matrix(1, 0, 0, 1, -28, -32), true, false);
		// Beyond the bitmap its edges go on
		addFill(new Matrix(1, 0, 0, 1, -10, -8), false, false);

		var turned = new Matrix();
		turned.scale(1.5, 1.5);
		turned.rotate(0.5);
		addFill(turned, true, true);
		addFill(turned, true, false);
		addFill(new Matrix(4, 0, 0, 4, -28, -32), false, false);
		addFill(new Matrix(4, 0, 0, 4, -28, -32), false, true);
	}

	private function addFill(matrix:Matrix, repeat:Bool, smooth:Bool):Void
	{
		addShape(function(graphics)
		{
			graphics.beginBitmapFill(Photo.create(16, 12), matrix, repeat, smooth);
			graphics.drawRect(-28, -32, 56, 64);
		});
	}
}
