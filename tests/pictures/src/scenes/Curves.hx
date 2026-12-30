package scenes;


/**
	Fills and lines of quadratic and cubic curves.
**/
class Curves extends Cells
{
	public function new()
	{
		super(3, 2);

		addShape(function(graphics)
		{
			graphics.beginFill(0x3080C0);
			graphics.moveTo(-26, 0);
			graphics.curveTo(-26, -30, 0, -30);
			graphics.curveTo(26, -30, 26, 0);
			graphics.curveTo(10, 0, 0, 30);
			graphics.curveTo(-10, 0, -26, 0);
		});

		addShape(function(graphics)
		{
			graphics.beginFill(0xC06030);
			graphics.moveTo(-24, 24);
			graphics.cubicCurveTo(-40, -50, 40, -50, 24, 24);
			graphics.cubicCurveTo(10, 0, -10, 40, -24, 24);
		});

		addShape(function(graphics)
		{
			graphics.lineStyle(4, 0x204080);
			graphics.moveTo(-24, 24);
			graphics.curveTo(0, -60, 24, 24);
			graphics.lineStyle(2, 0xC02020);
			graphics.moveTo(-24, -24);
			graphics.cubicCurveTo(40, -20, -40, 20, 24, 24);
		});

		addShape(function(graphics)
		{
			graphics.lineStyle(3, 0x208040);
			graphics.beginFill(0xC0F0C0);
			graphics.drawCircle(0, -14, 16);
			graphics.drawEllipse(-24, 8, 48, 20);
			graphics.endFill();
		});

		// Nearly a line, and one that turns back on itself
		addShape(function(graphics)
		{
			graphics.lineStyle(6, 0x804080);
			graphics.moveTo(-24, -20);
			graphics.curveTo(0, -18, 24, -20);
			graphics.moveTo(-20, 16);
			graphics.curveTo(30, 16, 0, 16);
		});

		addShape(function(graphics)
		{
			graphics.lineStyle(1, 0x000000);
			graphics.moveTo(0, 0);
			for (i in 1...13)
			{
				var angle = i * Math.PI / 4;
				var radius = i * 2.2;
				var middle = angle - Math.PI / 8;
				var reach = radius / Math.cos(Math.PI / 8);
				graphics.curveTo(Math.cos(middle) * reach, Math.sin(middle) * reach, Math.cos(angle) * radius, Math.sin(angle) * radius);
			}
		});
	}
}
