package;

import openfl.display.GraphicsPath;
import openfl.display.GraphicsPathCommand;
import openfl.display.Shape;
import openfl.Vector;
import utest.Assert;
import utest.Test;

class GraphicsPathTest extends Test
{
	public function test_commands()
	{
		// TODO: Confirm functionality

		var commands = new Vector<Int>();
		var graphicsPath = new GraphicsPath(commands);
		var exists = graphicsPath.commands;

		Assert.notNull(exists);
	}

	public function test_data()
	{
		// TODO: Confirm functionality

		var data = new Vector<Float>();
		var graphicsPath = new GraphicsPath(null, data);
		var exists = graphicsPath.data;

		Assert.notNull(exists);
	}

	public function test_winding()
	{
		// TODO: Confirm functionality

		var graphicsPath = new GraphicsPath();
		var exists = graphicsPath.winding;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var graphicsPath = new GraphicsPath();

		Assert.notNull(graphicsPath);
	}

	public function test_curveTo()
	{
		// TODO: Confirm functionality

		var graphicsPath = new GraphicsPath();
		var exists = graphicsPath.curveTo;

		Assert.notNull(exists);
	}

	public function test_lineTo()
	{
		// TODO: Confirm functionality

		var graphicsPath = new GraphicsPath();
		var exists = graphicsPath.lineTo;

		Assert.notNull(exists);
	}

	public function test_moveTo()
	{
		// TODO: Confirm functionality

		var graphicsPath = new GraphicsPath();
		var exists = graphicsPath.moveTo;

		Assert.notNull(exists);
	}

	public function test_wideLineTo()
	{
		var graphicsPath = new GraphicsPath();
		graphicsPath.wideLineTo(3, 4);

		// Two numbers that nothing uses come before the point
		Assert.equals(1, graphicsPath.commands.length);
		Assert.equals(GraphicsPathCommand.WIDE_LINE_TO, graphicsPath.commands[0]);
		Assert.equals("0 0 3 4", [for (value in graphicsPath.data) Std.string(value)].join(" "));
	}


	public function test_wideMoveTo()
	{
		var graphicsPath = new GraphicsPath();
		graphicsPath.wideMoveTo(3, 4);

		// Two numbers that nothing uses come before the point
		Assert.equals(1, graphicsPath.commands.length);
		Assert.equals(GraphicsPathCommand.WIDE_MOVE_TO, graphicsPath.commands[0]);
		Assert.equals("0 0 3 4", [for (value in graphicsPath.data) Std.string(value)].join(" "));
	}


	public function test_drawPathGoesOnAfterWideCommands()
	{
		var graphicsPath = new GraphicsPath();
		graphicsPath.wideMoveTo(10, 10);
		graphicsPath.wideLineTo(30, 10);
		graphicsPath.lineTo(30, 50);
		graphicsPath.lineTo(10, 50);

		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawPath(graphicsPath.commands, graphicsPath.data);
		shape.graphics.endFill();

		Assert.equals("(x=10, y=10, w=20, h=40)", shape.getBounds(shape).toString());
	}
}
