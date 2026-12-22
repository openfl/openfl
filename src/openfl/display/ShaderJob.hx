package openfl.display;

#if !flash
import haxe.Timer;
import openfl.display3D.Context3D;
import openfl.display._internal.Context3DShaderRunner;
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.events.ShaderEvent;
import openfl.utils.ByteArray;
import openfl.Lib;
import openfl.Vector;
#if lime
import lime.math.Vector2;
#end

/**
	A ShaderJob instance is used to execute a shader operation in stand-alone
	mode. The shader operation executes and returns its result data. It is up
	to the developer to determine how to use the result.
	There are two primary reasons for using a shader in stand-alone mode:

	* Processing non-image data: Using a ShaderJob instance you have control
	over input values and over how the shader result is used. The shader can
	return the result as binary data or number data instead of image data.
	* Background processing: Some shaders are complex and require a notable
	amount of time to execute. Executing a complex shader in the main
	execution of an application could slow down other parts of the application
	such as user interaction or updating the screen. Using a ShaderJob
	instance, you can execute the shader in the background. When the shader is
	executed in this way, the shader operation runs separate from the main
	execution of the application.

	The `shader` property (or constructor parameter) specifies the Shader
	instance representing the shader that is used for the operation. You
	provide any parameter or input that the shader expects using the
	associated ShaderParameter or ShaderInput instance.

	Before execution a ShaderJob operation, you provide an object into which
	the result is written, by setting it as the value of the `target`
	property. When the shader operation completes the result is written into
	the `target` object.

	To begin a background shader operation, call the `start()` method. When
	the operation finishes the result is written into the `target` object. At
	that point the ShaderJob instance dispatches a `complete` event, notifying
	listeners that the result is available.

	To execute a shader synchronously (that is, not running in the
	background), call the `start()` method and pass `true` as an argument. The
	shader runs in the main execution thread and your code pauses until the
	operation completes. When it finishes the result is written into the
	`target` object. At that point the application continues running at the
	next line of code.

	_OpenFL target support:_ The shader is GLSL, and it runs on the graphics
	processor with OpenGL or WebGL, once for each pixel or group of numbers of
	the result. A window that is drawn in software, and a program without one,
	cannot run it: `start()` throws an IllegalOperationError there, as it does
	for a ByteArray or Vector where the graphics processor's textures hold no
	numbers beyond 0 through 1. In the fragment shader, `openfl_TextureCoordv`
	times `openfl_TextureSize` is the position in the result, in pixels.
	`gl_FragColor` has four channels, so the result has four numbers for each
	pixel. An input of numbers has as many channels as its data fills, up to
	four.

	@event complete Dispatched when a ShaderJob that executes asynchronously
					finishes processing the data using the shader. A ShaderJob
					instance executes asynchronously when the `start()` method
					is called with a `false` value for the `waitForCompletion`
					parameter.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display3D.Context3D)
@:access(openfl.display3D.textures.TextureBase)
@:access(openfl.display.BitmapData)
@:access(openfl.display.Shader)
@:access(openfl.display.Stage)
class ShaderJob extends EventDispatcher
{
	/**
		The height of the result data in the `target` if it is a ByteArray or
		Vector<Float> instance. The size of the ByteArray or Vector<Float>
		instance is enlarged if necessary and existing data is overwritten.
	**/
	public var height:Int;

	/**
		The progress of a running shader. This property is a value from 0
		through 1. It is `NaN` until the `start()` method is called. Zero
		indicates that the operation waits or runs (0% complete), or that it
		was canceled. One indicates that the shader has completed its
		operation.
	**/
	public var progress(default, null):Float;

	/**
		The shader that's used for the operation. Any input or parameter that
		the shader expects must be provided using the ShaderInput or
		ShaderParameter property of the Shader instance's `data` property. An
		input must be provided using its corresponding ShaderInput even if it
		is the same as the `target` object.
		To process a ByteArray containing a linear array of data (as opposed
		to image data) set the corresponding ShaderInput instance's `height`
		to 1 and `width` to the number of 32-bit floating-point values in the
		ByteArray. In that case, the input in the shader must be defined with
		the `image1` data type.
	**/
	public var shader:Shader;

	/**
		The object into which the result of the shader operation is written.
		This object must be a BitmapData, ByteArray, or Vector<Float>
		instance.
	**/
	@SuppressWarnings("checkstyle:Dynamic") public var target:Dynamic;

	/**
		The width of the result data in the `target` if it is a ByteArray or
		Vector<Float> instance. The size of the ByteArray or Vector<Float>
		instance is enlarged if necessary and existing data is overwritten.
	**/
	public var width:Int;

	@:noCompletion private static var __queue:Array<ShaderJob> = [];

	@:noCompletion private var __context:Context3D;
	@:noCompletion private var __runningHeight:Int;
	@:noCompletion private var __runningShader:Shader;
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __runningTarget:Dynamic;
	@:noCompletion private var __runningWidth:Int;
	@:noCompletion private var __started:Bool;

	/**
		@param shader The shader to use for the operation.
		@param target The object into which the result of the shader operation
					  is written. This argument must be a BitmapData,
					  ByteArray, or Vector<Float> instance.
		@param width  The width of the result data in the `target` if it is a
					  ByteArray or Vector<Float> instance. The size of the
					  ByteArray or Vector<Float> instance is enlarged if
					  necessary and existing data is overwritten.
		@param height The height of the result data in the `target` if it is a
					  ByteArray or Vector<Float> instance. The size of the
					  ByteArray or Vector<Float> instance is enlarged if
					  necessary and existing data is overwritten.
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function new(shader:Shader = null, target:Dynamic = null, width:Int = 0, height:Int = 0)
	{
		super();

		this.height = height;
		this.shader = shader;
		this.target = target;
		this.width = width;

		progress = Math.NaN;
		__started = false;
	}

	/**
		Cancels the currently running shader operation. Any result data that
		is already computed is discarded. The `complete` event is not
		dispatched.
		Calling `cancel()` multiple times has no additional effect.

	**/
	public function cancel():Void
	{
		__queue.remove(this);
	}

	/**
		Starts a shader operation in synchronous or asynchronous mode,
		according to the value of the `waitForCompletion` parameter.
		In asynchronous mode (when `waitForCompletion` is `false`), which is
		the default, the ShaderJob execution runs in the background. The
		shader operation does not affect the responsiveness of the display or
		other operations. In asynchronous mode the `start()` call returns
		immediately and the program continues with the next line of code. When
		the asynchronous shader operation finishes, the result is available
		and the `complete` event is dispatched.

		Only one background ShaderJob operation executes at a time. Shader
		operations are held in a queue until they execute. If you call the
		`start()` method while a shader operation is executing, the additional
		operation is added to the end of the queue. Later, when its turn
		comes, it executes.

		To execute a shader operation in synchronous mode, call `start()` with
		a `true` value for the `waitForCompletion` parameter (the only
		parameter). Your code pauses at the point where `start()` is called
		until the shader operation completes. At that point the result is
		available and execution continues with the next line of code.

		When you call the `start()` method the Shader instance in the `shader`
		property is copied internally. The shader operation uses that internal
		copy, not a reference to the original shader. Any changes made to the
		shader, such as changing a parameter value, input, or bytecode, are
		not applied to the copied shader that's used for the shader
		processing. To incorporate shader changes into the shader processing,
		call the `cancel()` method (if necessary) and start a new ShaderJob: one
		that was started cannot be started again.

		While a shader operation is executing, the `target` object's value is
		not changed. When the operation finishes (and the `complete` event is
		dispatched in asynchronous mode) the entire result is written to the
		`target` object at one time. If the `target` object is a BitmapData
		instance and its `dispose()` method is called before the operation
		finishes, the `complete` event is still dispatched in asynchronous
		mode. However, the result data is not written to the BitmapData object
		because it is in a disposed state.

		@param waitForCompletion Specifies whether to execute the shader in
								 the background (`false`, the default) or in
								 the main program execution (`true`).
		@throws TypeError     When the `shader` or the `target` property is
							  `null`.
		@throws ArgumentError When the `target` property is not a BitmapData,
							  ByteArray, or Vector<Float> instance, when it is
							  a disposed BitmapData, or when it is one of the
							  others and `width` or `height` is not above 0.
		@throws ArgumentError When the job was started before, or its shader
							  has no program.
		@throws ArgumentError When the shader specifies an image input that
							  isn't provided.
		@throws ArgumentError When a ByteArray or Vector<Float> instance is
							  used as an input and the `width` and `height`
							  properties aren't specified for the ShaderInput,
							  or the specified values don't match the amount
							  of data in the input object. See the
							  `ShaderInput.input` property for more
							  information.
		@throws RangeError    When the `target` property is a fixed Vector of
							  another length than the result's.
		@throws IllegalOperationError When there is no OpenGL or WebGL to run
							  the shader.
		@event complete Dispatched when the operation finishes, if the
						`start()` method is called with a `waitForCompletion`
						argument of `false`.
	**/
	public function start(waitForCompletion:Bool = false):Void
	{
		if (__started)
		{
			throw new ArgumentError("Error #2172: The ShaderJob is already running or finished.", 2172);
		}

		if (shader == null)
		{
			throw new TypeError("Error #2007: Parameter shader must be non-null.", 2007);
		}

		if (target == null)
		{
			throw new TypeError("Error #2007: Parameter target must be non-null.", 2007);
		}

		if (!Context3DShaderRunner.hasProgram(shader))
		{
			throw new ArgumentError("Error #2171: The Shader object contains no byte code to execute.", 2171);
		}

		var width = width, height = height;
		var bitmapData:BitmapData = (target is BitmapData) ? target : null;

		if (bitmapData != null)
		{
			width = bitmapData.width;
			height = bitmapData.height;
		}

		if ((bitmapData != null && !bitmapData.__isValid)
			|| (bitmapData == null && Context3DShaderRunner.getNumberCount(target) == -1)
			|| width <= 0
			|| height <= 0)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		var copy = Context3DShaderRunner.copy(shader);
		Context3DShaderRunner.checkInputs(copy);

		if (bitmapData == null && !(target is ByteArrayData))
		{
			var vector:Vector<Float> = target;

			if (vector.fixed && vector.length != width * height * 4)
			{
				throw new RangeError("Error #1126: Cannot change the length of a fixed Vector.", 1126);
			}
		}

		var stage = Lib.current.stage;
		var context = stage != null ? stage.context3D : null;

		if (context == null || (bitmapData == null && !Context3DShaderRunner.supportsNumbers(context)))
		{
			throw new IllegalOperationError("Error #2014: Feature is not available at this time.", 2014);
		}

		__context = context;
		__runningHeight = height;
		__runningShader = copy;
		__runningTarget = target;
		__runningWidth = width;
		__started = true;
		progress = 0;

		if (waitForCompletion)
		{
			__execute();
		}
		else
		{
			__queue.push(this);
			if (__queue.length == 1) Timer.delay(__runNext, 1);
		}
	}

	@:noCompletion private static function __runNext():Void
	{
		var job = __queue.shift();
		// The one that was waited for may have been canceled
		if (job == null) return;
		if (__queue.length > 0) Timer.delay(__runNext, 1);
		// A lost context took the shader's program and textures with it
		if (Lib.current.stage.context3D != job.__context) return;

		var target:Dynamic = job.__runningTarget;
		job.__execute();

		var event = new ShaderEvent(ShaderEvent.COMPLETE);
		if ((target is BitmapData)) event.bitmapData = target;
		else if ((target is ByteArrayData)) event.byteArray = target;
		else event.vector = target;
		job.dispatchEvent(event);
	}

	@:noCompletion private function __execute():Void
	{
		var contextStage = __context.__stage.__beginContext();

		if ((__runningTarget is BitmapData))
		{
			var bitmapData:BitmapData = __runningTarget;
			// The event comes for a disposed target too, without a result
			if (bitmapData.__isValid) __runToBitmapData(bitmapData);
		}
		else
		{
			__runToNumbers();
		}

		Stage.__endContext(contextStage);

		__context = null;
		__runningShader = null;
		__runningTarget = null;
		progress = 1;
	}

	@:noCompletion private function __runToBitmapData(bitmapData:BitmapData):Void
	{
		#if lime
		var texture = __context.createRectangleTexture(__runningWidth, __runningHeight, BGRA, false);
		Context3DShaderRunner.run(__context, __runningShader, texture, __runningWidth, __runningHeight);

		if (bitmapData.readable)
		{
			var image = Context3DShaderRunner.readImage(__context, texture, __runningWidth, __runningHeight, bitmapData.transparent);
			bitmapData.image.copyPixels(image, image.rect, new Vector2());
		}
		else
		{
			// Kept on the graphics processor only, and it may be one of the inputs
			var shader = new DisplayObjectShader();
			shader.__init();
			shader.__texture.input = BitmapData.fromTexture(texture);
			Context3DShaderRunner.run(__context, shader, bitmapData.getTexture(__context), __runningWidth, __runningHeight, null, bitmapData.transparent);
			bitmapData.__dropOtherTextures();
		}

		texture.dispose();
		#end
	}

	@:noCompletion private function __runToNumbers():Void
	{
		#if lime
		var texture = Context3DShaderRunner.createNumberTexture(__context, __runningWidth, __runningHeight, null);
		Context3DShaderRunner.run(__context, __runningShader, texture, __runningWidth, __runningHeight);
		var numbers = Context3DShaderRunner.readNumberTexture(__context, texture, __runningWidth, __runningHeight);
		texture.dispose();

		var length = __runningWidth * __runningHeight * 4;

		if ((__runningTarget is ByteArrayData))
		{
			var byteArray:ByteArray = __runningTarget;
			byteArray.length = length * 4;
			byteArray.position = 0;

			for (i in 0...length)
			{
				byteArray.writeFloat(numbers[i]);
			}
		}
		else
		{
			var vector:Vector<Float> = __runningTarget;
			vector.length = length;

			for (i in 0...length)
			{
				vector[i] = numbers[i];
			}
		}
		#end
	}
}
#else
typedef ShaderJob = flash.display.ShaderJob;
#end
