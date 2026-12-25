package;

import utest.Assert;
import utest.Test;
#if !flash
import openfl.display.OpenGLRenderer;
import openfl.display3D.Context3D;
import openfl.display3D._internal.Context3DState;
import openfl.geom.Rectangle;
#end

#if !flash
@:access(openfl.display.OpenGLRenderer)
@:access(openfl.display3D.Context3D)
#end
class OpenGLRendererTest extends Test
{
	#if !flash
	private static var scales = [1.0, 1.25, 1.5, 1.75, 2.0, 3.0];

	private var context:Context3D;
	private var renderer:OpenGLRenderer;

	public function setup():Void
	{
		// what clips needs no OpenGL
		context = Type.createEmptyInstance(Context3D);
		context.__state = new Context3DState();
		renderer = Type.createEmptyInstance(OpenGLRenderer);
		renderer.__context3D = context;
	}

	// The pixels that the rectangle of the window clips to: the first ones, and those after the last ones
	private function clip(x:Float, y:Float, width:Float, height:Float, scale:Float, highDPI:Bool):Array<Int>
	{
		renderer.__pixelRatio = scale;
		context.__backBufferWantsBestResolution = highDPI;
		renderer.__scissorRect(new Rectangle(x * scale, y * scale, width * scale, height * scale));

		// Context3D multiplies by the scale of the window, and drops the fraction
		var rect = context.__state.scissorRectangle;
		var multiplier = highDPI ? scale : 1.0;
		var left = Std.int(rect.x * multiplier), top = Std.int(rect.y * multiplier);
		return [
			left,
			top,
			left + Std.int(rect.width * multiplier),
			top + Std.int(rect.height * multiplier)
		];
	}

	public function test_clipOfNeighborsLeavesNoGap()
	{
		for (highDPI in [false, true])
		{
			for (scale in scales)
			{
				for (size in [5.0, 7.0, 10.0, 10.5, 8.3])
				{
					for (start in [0.0, 0.5, 1.0, 3.3, -3.0, -7.6])
					{
						var gaps = 0;
						var previous = clip(start, start, size, size, scale, highDPI);
						for (i in 1...10)
						{
							var next = clip(start + i * size, start + i * size, size, size, scale, highDPI);
							if (next[0] > previous[2] || next[1] > previous[3]) gaps++;
							previous = next;
						}
						Assert.equals(0, gaps, 'gaps between clips of $size from $start at $scale');
					}
				}
			}
		}
	}

	public function test_clipHasThePixelsThatItTouches()
	{
		for (highDPI in [false, true])
		{
			for (scale in scales)
			{
				// also where the rectangle begins outside of the window
				for (start in [0.0, 1.0, 3.3, 40.0, -1.0, -3.0, -7.6, -10.0])
				{
					for (size in [20.0, 20.5, 33.3])
					{
						var first = Math.floor(start * scale + 0.001);
						var end = Math.ceil((start + size) * scale - 0.001);
						Assert.same([first, first, end, end], clip(start, start, size, size, scale, highDPI), 'clip of $size from $start at $scale');
					}
				}
			}
		}
	}

	public function test_emptyClip()
	{
		Assert.same([10, 10, 10, 10], clip(10, 10, 0, 0, 1, false));
		Assert.same([15, 15, 15, 15], clip(10, 10, 0, 0, 1.5, true));
	}
	#else
	@Ignored
	public function test_clip() {}
	#end
}
