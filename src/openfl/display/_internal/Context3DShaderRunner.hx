package openfl.display._internal;

#if !flash
import openfl.display.BitmapData;
import openfl.display.Shader;
import openfl.display.ShaderInput;
import openfl.display3D.Context3D;
import openfl.display3D._internal.Context3DState;
import openfl.display3D.textures.RectangleTexture;
import openfl.display3D.textures.TextureBase;
import openfl.errors.ArgumentError;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.utils.ByteArray;
import openfl.utils._internal.Float32Array;
import openfl.utils._internal.UInt8Array;
import openfl.Vector;
#if lime
import lime.graphics.Image;
import lime.graphics.ImageBuffer;
import lime.math.Vector2;
import lime.utils.Log;
#end

/**
	Runs a shader for each pixel of a texture, outside the display list: for a
	ShaderJob, a line's shader and a shader that blends a display object.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display3D._internal.Context3DState)
@:access(openfl.display3D.textures.TextureBase)
@:access(openfl.display3D.Context3D)
@:access(openfl.display.BitmapData)
@:access(openfl.display.Shader)
@:access(openfl.display.ShaderInput)
@:access(openfl.display.ShaderParameter)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Point)
@SuppressWarnings("checkstyle:FieldDocComment")
class Context3DShaderRunner
{
	private static inline var RGBA32F:Int = 0x8814;

	/**
		Whether the object has a program to run. An OpenFL shader's is its GLSL
		source.
	**/
	public static inline function hasProgram(shader:Shader):Bool
	{
		return shader.__glFragmentSource != null && shader.__glVertexSource != null;
	}

	/**
		A copy that keeps the shader's program, inputs and parameters as they
		are now, as Flash Player does when it is given a shader.
	**/
	public static function copy(shader:Shader):Shader
	{
		shader.__init();

		var copy = new Shader();
		copy.precisionHint = shader.precisionHint;
		copy.__glFragmentSource = shader.__glFragmentSource;
		copy.__glVertexSource = shader.__glVertexSource;
		copy.__init();
		copy.__resultChannels = shader.__resultChannels;

		for (i in 0...shader.__inputBitmapData.length)
		{
			// An input may hold numbers instead of a BitmapData
			var from:ShaderInput<Dynamic> = cast shader.__inputBitmapData[i];
			var to:ShaderInput<Dynamic> = cast copy.__inputBitmapData[i];
			to.channels = from.channels;
			to.filter = from.filter;
			to.height = from.height;
			to.input = from.input;
			to.mipFilter = from.mipFilter;
			to.width = from.width;
			to.wrap = from.wrap;
			to.__sizeName = from.__sizeName;
		}

		for (i in 0...shader.__paramBool.length)
		{
			var value = shader.__paramBool[i].value;
			if (value != null) copy.__paramBool[i].value = value.copy();
			copy.__paramBool[i].__isFilled = shader.__paramBool[i].__isFilled;
		}

		for (i in 0...shader.__paramFloat.length)
		{
			var value = shader.__paramFloat[i].value;
			if (value != null) copy.__paramFloat[i].value = value.copy();
			copy.__paramFloat[i].__isFilled = shader.__paramFloat[i].__isFilled;
		}

		for (i in 0...shader.__paramInt.length)
		{
			var value = shader.__paramInt[i].value;
			if (value != null) copy.__paramInt[i].value = value.copy();
			copy.__paramInt[i].__isFilled = shader.__paramInt[i].__isFilled;
		}

		return copy;
	}

	/**
		Throws the error Flash Player throws when an input of the shader, from
		the one at `first`, has no data, or numbers without the size they need.
	**/
	public static function checkInputs(shader:Shader, first:Int = 0):Void
	{
		var error = getInputError(shader, first);
		if (error != null) throw error;
	}

	/**
		The error that `checkInputs()` throws, or `null` where it throws none.
	**/
	public static function getInputError(shader:Shader, first:Int = 0):ArgumentError
	{
		for (i in first...shader.__inputBitmapData.length)
		{
			var input:ShaderInput<Dynamic> = cast shader.__inputBitmapData[i];
			var value:Dynamic = input.input;

			if ((value is BitmapData)) continue;

			var length = getNumberCount(value);

			if (length == -1)
			{
				// OpenFL's own sources declare these for every shader, so one without a
				// value is no input that the shader's author asked for
				if (value == null && (input.name == "bitmap" || input.name == "openfl_Texture")) continue;

				return new ArgumentError("Error #2164: The Shader input " + input.name + " is missing or an unsupported type.", 2164);
			}

			if (input.width <= 0 || input.height <= 0)
			{
				return new ArgumentError("Error #2166: The Shader input " + input.name + " lacks valid dimensions.", 2166);
			}

			if (length < input.width * input.height * Math.max(1, input.channels))
			{
				return new ArgumentError("Error #2165: The Shader input " + input.name + " does not have enough data.", 2165);
			}
		}

		return null;
	}

	/**
		Makes the program of a shader, a copy, and gives `false` if its source
		has an error, which the log shows.
	**/
	public static function createProgram(context:Context3D, shader:Shader):Bool
	{
		#if lime
		shader.__context = context;

		try
		{
			shader.__init();
		}
		catch (e:Dynamic)
		{
			// The log can be set to throw what it is given
			Log.warn(Std.string(e));
			return false;
		}

		var gl = context.gl;
		return gl.getProgramParameter(shader.glProgram, gl.LINK_STATUS) != 0;
		#else
		return false;
		#end
	}

	/**
		How many numbers a ByteArray or a Vector of numbers holds, or -1 for any
		other object.
	**/
	public static function getNumberCount(value:Dynamic):Int
	{
		if ((value is ByteArrayData))
		{
			var bytes:ByteArray = value;
			return Std.int(bytes.length / 4);
		}

		if (isFloatVector(value))
		{
			var vector:Vector<Float> = value;
			return vector.length;
		}

		return -1;
	}

	private static function isFloatVector(value:Dynamic):Bool
	{
		#if (openfljs && js)
		return (value is Array) && Reflect.hasField(value, "fixed");
		#else
		var type = Type.getClass(value);
		return type != null && Type.getClassName(type) == "openfl._Vector.FloatVector";
		#end
	}

	/**
		Whether textures of this context can hold numbers beyond 0 through 1, to
		read and to draw into.
	**/
	public static function supportsNumbers(context:Context3D):Bool
	{
		#if lime
		var gl = context.gl;
		var texture = createNumberTexture(context, 1, 1, null);

		var state = context.__state;
		context.__state = createState(state);
		context.setRenderToTexture(texture);
		context.__flushGLFramebuffer();
		var supported = gl.checkFramebufferStatus(gl.FRAMEBUFFER) == gl.FRAMEBUFFER_COMPLETE;
		context.__state = state;

		texture.dispose();
		return supported;
		#else
		return false;
		#end
	}

	// A texture that holds the numbers given for an input
	private static function uploadNumbers(context:Context3D, input:ShaderInput<Dynamic>):RectangleTexture
	{
		#if lime
		var size = input.width * input.height;
		// GLSL does not say how many channels it reads, so the amount of data does
		var channels = input.channels > 0 ? input.channels : Std.int(getNumberCount(input.input) / size);
		if (channels > 4) channels = 4;
		var numbers = readNumbers(input.input, size * channels);
		var data = new Float32Array(size * 4);

		for (i in 0...size)
		{
			data[i * 4 + 3] = 1;

			for (j in 0...channels)
			{
				data[i * 4 + j] = numbers[i * channels + j];
			}
		}

		return createNumberTexture(context, input.width, input.height, data);
		#else
		return null;
		#end
	}

	private static function readNumbers(value:Dynamic, count:Int):Array<Float>
	{
		if ((value is ByteArrayData))
		{
			var bytes:ByteArray = value;
			var position = bytes.position;
			bytes.position = 0;
			var numbers = [for (i in 0...count) bytes.readFloat()];
			bytes.position = position;
			return numbers;
		}

		var vector:Vector<Float> = value;
		return [for (i in 0...count) vector[i]];
	}

	/**
		A texture of four numbers a pixel, filled with `data`.
	**/
	public static function createNumberTexture(context:Context3D, width:Int, height:Int, data:Float32Array):RectangleTexture
	{
		var texture = context.createRectangleTexture(width, height, BGRA, false);

		#if lime
		var gl = context.gl;
		var internalFormat = RGBA32F;

		#if (js && html5)
		if (context.__context.webgl2 != null)
		{
			gl.getExtension("EXT_color_buffer_float");
		}
		else
		{
			gl.getExtension("OES_texture_float");
			gl.getExtension("WEBGL_color_buffer_float");
			internalFormat = gl.RGBA;
		}
		#else
		if (context.__context.type == OPENGLES)
		{
			if (Std.parseFloat(context.__context.version) >= 3)
			{
				gl.getExtension("EXT_color_buffer_float");
			}
			else
			{
				gl.getExtension("OES_texture_float");
				internalFormat = gl.RGBA;
			}
		}
		#end

		context.__bindGLTexture2D(texture.__textureID);
		#if (js && html5)
		// The upload of a bitmap may have left this on
		gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, 0);
		#end
		gl.texImage2D(gl.TEXTURE_2D, 0, internalFormat, width, height, 0, gl.RGBA, gl.FLOAT, data);
		context.__bindGLTexture2D(null);
		texture.__setLevelMemory(0, width * height * 16);
		#end

		return texture;
	}

	/**
		Runs the shader, a copy, for each pixel of `target`. `matrix` leads from
		the target's pixels to the space the shader is drawn in, where
		`openfl_TextureCoordv` times `openfl_TextureSize` is the position.
	**/
	public static function run(context:Context3D, shader:Shader, target:TextureBase, width:Int, height:Int, matrix:Matrix = null,
			writeAlpha:Bool = true):Void
	{
		#if lime
		var state = context.__state;
		var blendEquation = context.__contextState.__glBlendEquation;
		var blendEquationAlpha = context.__contextState.__glBlendEquationAlpha;
		context.__state = createState(state);

		context.setRenderToTexture(target);
		context.setBlendFactors(ONE, ZERO);
		context.setColorMask(true, true, true, writeAlpha);

		var numbers:Array<{input:ShaderInput<Dynamic>, value:Dynamic, texture:RectangleTexture}> = [];

		for (i in 0...shader.__inputBitmapData.length)
		{
			var input:ShaderInput<Dynamic> = cast shader.__inputBitmapData[i];
			if (getNumberCount(input.input) == -1) continue;

			var texture = uploadNumbers(context, input);
			numbers.push({input: input, value: input.input, texture: texture});
			input.input = BitmapData.fromTexture(texture);
			input.__hasNumbers = true;
		}

		shader.__context = context;
		shader.__init();
		context.setProgram(shader.program);
		context.__flushGLProgram();
		shader.__enable();
		context.__state.shader = shader;

		// The position is measured in the first input's pixels
		var textureWidth:Float = width, textureHeight:Float = height;
		var input = shader.__inputBitmapData[0];

		if (input != null && input.input != null)
		{
			input.input.getTexture(context);
			textureWidth = input.input.__textureWidth;
			textureHeight = input.input.__textureHeight;
		}

		if (shader.__alpha != null) shader.__alpha.value = [1];
		if (shader.__colorMultiplier != null) shader.__colorMultiplier.value = [1, 1, 1, 1];
		if (shader.__colorOffset != null) shader.__colorOffset.value = [0, 0, 0, 0];
		if (shader.__hasColorTransform != null) shader.__hasColorTransform.value = [false];
		if (shader.__matrix != null) shader.__matrix.value = [2 / width, 0, 0, 0, 0, 2 / height, 0, 0, 0, 0, 1, 0, -1, -1, 0, 1];
		if (shader.__textureSize != null) shader.__textureSize.value = [textureWidth, textureHeight];
		shader.__update();

		var data = new Float32Array(16);
		var point = Point.__pool.get();

		for (i in 0...4)
		{
			var x = (i & 1) * width;
			var y = (i >> 1) * height;
			point.setTo(x, y);
			if (matrix != null) matrix.__transformPoint(point);
			data[i * 4] = x;
			data[i * 4 + 1] = y;
			data[i * 4 + 2] = point.x / textureWidth;
			data[i * 4 + 3] = point.y / textureHeight;
		}

		Point.__pool.release(point);

		var vertexBuffer = context.createVertexBuffer(4, 4);
		vertexBuffer.uploadFromTypedArray(data);
		if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, vertexBuffer, 0, FLOAT_2);
		if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index, vertexBuffer, 2, FLOAT_2);
		context.drawTriangles(context.__quadIndexBuffer, 0, 2);

		// Leaves nothing bound that a later draw, such as one of a Stage3D program, would undo in its own state
		if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, null);
		if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index, null);
		context.__state.shader = null;
		context.setProgram(null);
		context.__flushGLProgram();
		vertexBuffer.dispose();

		for (item in numbers)
		{
			item.input.input = item.value;
			item.input.__hasNumbers = false;
			item.texture.dispose();
		}

		context.__setGLBlendEquation(blendEquation, blendEquationAlpha);
		context.__state = state;
		#end
	}

	/**
		The shader's result as a new, transparent bitmap.
	**/
	public static function runToBitmapData(context:Context3D, shader:Shader, width:Int, height:Int, matrix:Matrix = null):BitmapData
	{
		var bitmapData = new BitmapData(width, height, true, 0);

		#if lime
		var texture = context.createRectangleTexture(width, height, BGRA, true);
		run(context, shader, texture, width, height, matrix);
		var image = readImage(context, texture, width, height, true);
		bitmapData.image.copyPixels(image, image.rect, new Vector2());
		texture.dispose();
		#end

		return bitmapData;
	}

	/**
		The colors of a texture as an image, for a bitmap that keeps an alpha or
		one that does not.
	**/
	public static function readImage(context:Context3D, texture:TextureBase, width:Int, height:Int, transparent:Bool):#if lime Image #else Dynamic #end
	{
		#if lime
		var gl = context.gl;
		var data = new UInt8Array(width * height * 4);
		var state = context.__state;
		context.__state = createState(state);
		context.setRenderToTexture(texture);
		context.__flushGLFramebuffer();
		gl.readPixels(0, 0, width, height, gl.RGBA, gl.UNSIGNED_BYTE, data);
		context.__state = state;

		if (!transparent)
		{
			for (i in 0...width * height)
			{
				data[i * 4 + 3] = 0xFF;
			}
		}

		var buffer = new ImageBuffer(data, width, height, 32, RGBA32);
		buffer.premultiplied = true;
		var image = new Image(buffer, 0, 0, width, height, null, DATA);
		#if (js && html5)
		// A canvas takes colors that are not multiplied by their alpha
		image.premultiplied = false;
		#end
		return image;
		#else
		return null;
		#end
	}

	/**
		The numbers of a texture made with `createNumberTexture()`.
	**/
	public static function readNumberTexture(context:Context3D, texture:TextureBase, width:Int, height:Int):Float32Array
	{
		#if lime
		var gl = context.gl;
		var data = new Float32Array(width * height * 4);
		var state = context.__state;
		context.__state = createState(state);
		context.setRenderToTexture(texture);
		context.__flushGLFramebuffer();
		gl.readPixels(0, 0, width, height, gl.RGBA, gl.FLOAT, data);
		context.__state = state;
		return data;
		#else
		return null;
		#end
	}

	// The context keeps what it was told in one object and sets it in OpenGL only when it draws, so a
	// state of our own leaves the caller's as it was
	private static function createState(state:Context3DState):Context3DState
	{
		var own = new Context3DState();
		own.__primaryGLFramebuffer = state.__primaryGLFramebuffer;
		return own;
	}
}
#end
