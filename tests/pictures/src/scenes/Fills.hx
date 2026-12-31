package scenes;


/**
	Fills of one color: each kind of shape, and half transparent ones that overlap.
**/
class Fills extends Cells
{
	public function new()
	{
		super(4, 2);

		addShape(function(graphics)
		{
			graphics.beginFill(0x3060A0);
			graphics.drawRect(-20, -30, 40, 20);
			graphics.drawRect(-20, 5, 12, 25);
			graphics.endFill();
			graphics.beginFill(0xE08020);
			graphics.drawRect(0, 5, 20, 25);
		});

		addShape(function(graphics)
		{
			graphics.beginFill(0x30A060);
			graphics.drawRoundRect(-20, -32, 40, 30, 16, 16);
			graphics.beginFill(0xA03060);
			graphics.drawRoundRect(-20, 4, 40, 28, 30, 12);
		});

		addShape(function(graphics)
		{
			graphics.beginFill(0xC04040);
			graphics.drawCircle(0, -14, 18);
			graphics.beginFill(0x4040C0);
			graphics.drawEllipse(-22, 10, 44, 20);
		});

		addShape(function(graphics)
		{
			graphics.beginFill(0x208080);
			graphics.drawRoundRectComplex(-20, -30, 40, 60, 0, 6, 12, 20);
		});

		// Two fills on one another, and one fill that overlaps itself
		addShape(function(graphics)
		{
			graphics.beginFill(0xFF0000, 0.5);
			graphics.drawRect(-20, -30, 28, 28);
			graphics.beginFill(0x0000FF, 0.5);
			graphics.drawRect(-8, -18, 28, 28);
			graphics.beginFill(0x00A000, 0.5);
			graphics.drawRect(-20, 14, 24, 18);
			graphics.drawRect(-4, 14, 24, 18);
		});

		addShape(function(graphics)
		{
			graphics.beginFill(0xF0C040);
			graphics.moveTo(-18, -30);
			graphics.lineTo(18, -30);
			graphics.lineTo(0, -4);
			graphics.lineTo(-18, -30);
			graphics.lineStyle(2, 0x202020);
			graphics.moveTo(-18, 30);
			graphics.lineTo(0, 4);
			graphics.lineTo(18, 30);
			graphics.lineTo(-18, 30);
		});

		addShape(function(graphics)
		{
			graphics.beginFill(0x8060C0);
			graphics.moveTo(0, -32);
			graphics.lineTo(8, -10);
			graphics.lineTo(22, -10);
			graphics.lineTo(10, 4);
			graphics.lineTo(16, 30);
			graphics.lineTo(0, 14);
			graphics.lineTo(-16, 30);
			graphics.lineTo(-10, 4);
			graphics.lineTo(-22, -10);
			graphics.lineTo(-8, -10);
			graphics.lineTo(0, -32);
		});

		// What clear() leaves
		var shape = addShape(function(graphics)
		{
			graphics.beginFill(0xFF0000);
			graphics.drawRect(-24, -36, 48, 72);
			graphics.clear();
			graphics.beginFill(0x606060);
			graphics.drawRect(-10, -10, 20, 20);
		});
		shape.graphics.beginFill(0xB0B0B0);
		shape.graphics.drawRect(-10, 14, 20, 10);
	}
}
