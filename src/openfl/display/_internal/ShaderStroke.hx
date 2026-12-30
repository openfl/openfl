package openfl.display._internal;

#if !flash
import openfl.display.BitmapData;
import openfl.display.Graphics;
import openfl.display.Shader;
import openfl.display.ShaderInput;
import openfl.display3D.Context3D;
import openfl.geom.Matrix;

/**
	The bitmap that a software renderer draws a line with, for a line that has
	a shader.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
@:access(openfl.display.Graphics)
@:access(openfl.display.Shader)
@SuppressWarnings("checkstyle:FieldDocComment")
class ShaderStroke
{
	/**
		The context that runs the shaders of lines, set by OpenGLRenderer while
		a software renderer draws a shape's lines for it.
	**/
	public static var context:Context3D;

	public var bitmapData(default, null):BitmapData;

	/**
		Leads from the bitmap's pixels to the space the lines are drawn in, whose
		origin is the corner of the shape's bounds.
	**/
	public var matrix(default, null):Matrix;

	public var repeat(default, null):Bool;
	public var smooth(default, null):Bool;

	/**
		`bitmapData` is null where there is nothing to draw the line with.
	**/
	public function new(graphics:Graphics, shader:Shader, shaderMatrix:Matrix)
	{
		var bounds = graphics.__renderBounds;

		if (context != null)
		{
			// The shader runs once for each pixel of the shape's bitmap, so that a line shows its result unscaled
			matrix = graphics.__renderTransform.clone();
			matrix.invert();

			var toShader = matrix.clone();
			toShader.translate(bounds.x, bounds.y);

			if (shaderMatrix != null)
			{
				var inverse = shaderMatrix.clone();
				inverse.invert();
				toShader.concat(inverse);
			}

			bitmapData = Context3DShaderRunner.runToBitmapData(context, shader, graphics.__width, graphics.__height, toShader);
			repeat = false;
			smooth = false;
			return;
		}

		// Without OpenGL, the first input stands in for the result, as it does for beginShaderFill()
		var input:ShaderInput<Dynamic> = cast shader.__inputBitmapData[0];

		if (input != null && (input.input is BitmapData))
		{
			var source:BitmapData = input.input;

			if (source.readable)
			{
				bitmapData = source;
				matrix = shaderMatrix != null ? shaderMatrix.clone() : new Matrix();
				matrix.translate(-bounds.x, -bounds.y);
				repeat = input.wrap != CLAMP;
				smooth = input.filter != NEAREST;
			}
		}
	}
}
#end
