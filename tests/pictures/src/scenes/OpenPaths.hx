package scenes;


/**
	Paths that nothing closes but the end of the fill, or the start of the next one: a line goes along that side too.
**/
class OpenPaths extends Cells
{
	public function new()
	{
		super(3, 2);

		// Another path follows
		addShape(function(graphics)
		{
			graphics.lineStyle(3, 0x202020);
			graphics.beginFill(0xF0C040);
			graphics.moveTo(-22, -28);
			graphics.lineTo(22, -28);
			graphics.lineTo(0, -4);
			graphics.moveTo(-22, 28);
			graphics.lineTo(0, 4);
			graphics.lineTo(22, 28);
			graphics.endFill();
		});

		// Another fill follows
		addShape(function(graphics)
		{
			graphics.lineStyle(3, 0x204080);
			graphics.beginFill(0x80C0F0);
			graphics.moveTo(-22, -28);
			graphics.lineTo(22, -28);
			graphics.lineTo(0, -4);
			graphics.beginFill(0xF080A0);
			graphics.moveTo(-22, 28);
			graphics.lineTo(0, 4);
			graphics.lineTo(22, 28);
		});

		// Nothing follows
		addShape(function(graphics)
		{
			graphics.lineStyle(3, 0x206020);
			graphics.beginFill(0xA0E0A0);
			graphics.moveTo(-22, -20);
			graphics.lineTo(22, -20);
			graphics.lineTo(22, 20);
		});

		// The line changes on the way
		addShape(function(graphics)
		{
			graphics.lineStyle(3, 0x202020);
			graphics.beginFill(0xF0C040);
			graphics.moveTo(-22, -20);
			graphics.lineTo(22, -20);
			graphics.lineStyle(3, 0xE02020);
			graphics.lineTo(22, 20);
			graphics.lineTo(-22, 20);
			graphics.endFill();
		});

		// A rectangle follows
		addShape(function(graphics)
		{
			graphics.lineStyle(3, 0x602080);
			graphics.beginFill(0xD0B0F0);
			graphics.moveTo(-22, -28);
			graphics.curveTo(0, 0, 22, -28);
			graphics.drawRect(-16, 4, 32, 22);
			graphics.endFill();
		});

		// No fill, so nothing closes it
		addShape(function(graphics)
		{
			graphics.lineStyle(3, 0x202020);
			graphics.moveTo(-22, -28);
			graphics.lineTo(22, -28);
			graphics.lineTo(0, -4);
			graphics.moveTo(-22, 28);
			graphics.lineTo(0, 4);
			graphics.lineTo(22, 28);
		});
	}
}
