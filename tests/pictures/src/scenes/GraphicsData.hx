package scenes;

import openfl.display.CapsStyle;
import openfl.display.GradientType;
import openfl.display.GraphicsBitmapFill;
import openfl.display.GraphicsEndFill;
import openfl.display.GraphicsGradientFill;
import openfl.display.GraphicsPath;
import openfl.display.GraphicsSolidFill;
import openfl.display.GraphicsStroke;
import openfl.display.IGraphicsData;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.geom.Matrix;
import openfl.Vector;

/**
	What drawGraphicsData() draws of fills, lines and paths.
**/
class GraphicsData extends Cells
{
	public function new()
	{
		super(3, 1);

		var path = new GraphicsPath();
		path.moveTo(-26, -40);
		path.lineTo(26, -40);
		path.curveTo(26, 0, 0, 0);
		path.curveTo(-26, 0, -26, -40);

		var second = new GraphicsPath(Vector.ofArray([1, 2, 2, 2]), Vector.ofArray(([-20, 20, 20, 20, 0, 50, -20, 20] : Array<Float>)));
		var stroke = new GraphicsStroke(4, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.MITER, 3, new GraphicsSolidFill(0x203040));

		addData([new GraphicsSolidFill(0x60B0E0), stroke, path, new GraphicsEndFill(), second]);

		var matrix = new Matrix();
		matrix.createGradientBox(52, 90, Math.PI / 2, -26, -40);
		addData([
			new GraphicsGradientFill(GradientType.LINEAR, [0xF0E040, 0xC02040], [1, 1], [0, 255], matrix),
			path,
			second
		]);
		addData([
			new GraphicsBitmapFill(Photo.create(20, 20), new Matrix(1, 0, 0, 1, -26, -40)),
			path,
			new GraphicsStroke(6, false, LineScaleMode.NORMAL, CapsStyle.ROUND, JointStyle.ROUND, 3, new GraphicsSolidFill(0x40A040, 0.6)),
			second
		]);
	}

	private function addData(data:Array<IGraphicsData>):Void
	{
		addShape(function(graphics)
		{
			graphics.drawGraphicsData(Vector.ofArray(data));
		});
	}
}
