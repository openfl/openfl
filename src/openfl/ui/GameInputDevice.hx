package openfl.ui;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.MemoryError;
import openfl.errors.RangeError;
import openfl.events.Event;
import openfl.utils.ByteArray;
import openfl.Lib;
#if lime
import lime.ui.Gamepad;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.ui.GameInputControl)
@:final class GameInputDevice
{
	/**
		The most values that can be cached. `startCachingSamples()` throws a memory error if
		the number of samples times the number of controls is greater.
	**/
	public static inline var MAX_BUFFER_SIZE:Int = 32000;

	/**
		Enables or disables this device.
	**/
	public var enabled:Bool = false;

	/**
		Returns the ID of this device.
	**/
	public var id(default, null):String;

	/**
		Returns the name of this device.
	**/
	public var name(default, null):String;

	/**
		Returns the number of controls on this device.
	**/
	public var numControls(get, never):Int;

	/**
		Specifies the rate (in milliseconds) at which to retrieve control values.

		This is how often `startCachingSamples()` takes a sample, at most once per frame. The
		default is 0, which is every frame.
	**/
	public var sampleInterval:Int = 0;

	@:noCompletion private var __axis:Map<Int, GameInputControl> = new Map();
	@:noCompletion private var __button:Map<Int, GameInputControl> = new Map();
	@:noCompletion private var __controls:Array<GameInputControl> = new Array();
	#if lime
	@:noCompletion private var __gamepad:Gamepad;
	#end
	// The controls whose values are cached, or null if there is no caching
	@:noCompletion private var __sampledControls:Array<GameInputControl>;
	// For each of them, its value in the sample before
	@:noCompletion private var __sampledValues:Array<Float>;
	@:noCompletion private var __samples:Array<Array<Float>>;
	@:noCompletion private var __sampleTime:Int;
	@:noCompletion private var __maxSamples:Int;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(GameInputDevice.prototype, {
			"numControls": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_numControls (); }")},
		});
	}
	#end

	@:noCompletion private function new(id:String, name:String)
	{
		this.id = id;
		this.name = name;

		var control:GameInputControl;

		for (i in 0...6)
		{
			control = new GameInputControl(this, "AXIS_" + i, -1, 1);
			__axis.set(i, control);
			__controls.push(control);
		}

		for (i in 0...15)
		{
			control = new GameInputControl(this, "BUTTON_" + i, 0, 1);
			__button.set(i, control);
			__controls.push(control);
		}
	}

	/**
		Writes cached sample values to the ByteArray, and clears the cache.

		Each value is written as a double. The oldest sample is the first, and each of them
		has a value for every control that was given to `startCachingSamples()`, in that
		order. If the value of a control has not changed since the sample before, `NaN` is
		written instead.

		If the device is not enabled, or no samples are being cached, there are no samples to
		write.

		@param	data	The ByteArray to write to.
		@param	append	If `true`, the values are written after what the ByteArray holds. If
						`false`, it is cleared first. An array that is always appended to
						grows without an end, unless you clear it yourself.
		@return	The number of samples written, each of which has a value for every control.
		@throws	ArgumentError	The `data` is `null`.
	**/
	public function getCachedSamples(data:ByteArray, append:Bool = false):Int
	{
		if (data == null)
		{
			throw new ArgumentError("Error #2007: Parameter data must be non-null.", 2007);
		}

		if (append)
		{
			data.position = data.length;
		}
		else
		{
			data.clear();
		}

		if (!enabled || __sampledControls == null) return 0;

		var samples = __samples;
		__samples = [];

		for (sample in samples)
		{
			for (value in sample)
			{
				data.writeDouble(value);
			}
		}

		return samples.length;
	}

	/**
		Retrieves a specific control from a device.
		@param	i
		@return
	**/
	public function getControlAt(i:Int):GameInputControl
	{
		if (i >= 0 && i < __controls.length)
		{
			return __controls[i];
		}

		return null;
	}

	/**
		Makes the device rumble. A new call replaces a rumble that is still running.

		Nothing happens when the device or the platform does not support it. This method
		requires Lime 8.3 or newer, and is not available on the Flash target.

		@param	lowFrequencyRumble	The strength of the low frequency (strong) motor, from
		0 to 1.
		@param	highFrequencyRumble	The strength of the high frequency (weak) motor, from 0
		to 1. It is ignored by devices that have one motor only.
		@param	duration	How long to rumble, in milliseconds. A value of 0 stops the device.
		Some platforms limit how long this can be.
	**/
	public function rumble(lowFrequencyRumble:Float, highFrequencyRumble:Float, duration:Int):Void
	{
		#if (lime >= "8.3.0")
		if (__gamepad == null) return;

		if (duration <= 0)
		{
			// SDL would go on without end
			__gamepad.rumble(0, 0, 0);
			return;
		}

		// Browsers refuse other values
		__gamepad.rumble(Math.max(0, Math.min(1, lowFrequencyRumble)), Math.max(0, Math.min(1, highFrequencyRumble)), duration);
		#end
	}

	/**
		Requests this device to start keeping a cache of sampled values, which
		`getCachedSamples()` returns. The `change` event of a control tells about a new value
		once per frame, too, but the cache keeps the values of several frames.

		A sample is taken as often as `sampleInterval` says, while the device is enabled. When
		there are more samples than `numSamples`, the oldest are dropped. If samples are
		already being cached, the caching starts again, without those.

		@param	numSamples	The number of samples to keep.
		@param	controls	The `id` values of the controls to sample. Each sample has its
							values in this order.
		@throws	ArgumentError	The `controls` are `null` or empty, or this device has no
								control with one of the IDs.
		@throws	MemoryError		The number of samples times the number of controls is greater
								than `MAX_BUFFER_SIZE`.
		@throws	RangeError		The number of samples is 0 or less.
	**/
	public function startCachingSamples(numSamples:Int, controls:Vector<String>):Void
	{
		if (controls == null)
		{
			throw new ArgumentError("Error #2007: Parameter controls must be non-null.", 2007);
		}
		if (numSamples <= 0)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		if (controls.length == 0)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		var sampledControls:Array<GameInputControl> = [];
		for (id in controls)
		{
			var found:GameInputControl = null;
			for (control in __controls)
			{
				if (control.id == id) found = control;
			}
			if (found == null)
			{
				throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
			}
			sampledControls.push(found);
		}

		// Divided, as the product may be too large for an Int
		if (numSamples > MAX_BUFFER_SIZE / controls.length)
		{
			throw new MemoryError("Error #1000: The system is out of memory.", 1000);
		}

		stopCachingSamples();

		__maxSamples = numSamples;
		__sampledControls = sampledControls;
		__sampledValues = [for (control in sampledControls) Math.NaN];
		__samples = [];
		__sampleTime = Lib.getTimer() - sampleInterval;
		Lib.current.addEventListener(Event.ENTER_FRAME, __onEnterFrame);
	}

	/**
		Stops sample caching, and drops the samples that were not read. The controls keep
		their latest values.
	**/
	public function stopCachingSamples():Void
	{
		if (__sampledControls == null) return;

		Lib.current.removeEventListener(Event.ENTER_FRAME, __onEnterFrame);
		__sampledControls = null;
		__sampledValues = null;
		__samples = null;
	}

	@:noCompletion private function __onEnterFrame(event:Event):Void
	{
		var time = Lib.getTimer();
		if (!enabled || time - __sampleTime < sampleInterval) return;
		__sampleTime = time;

		var sample:Array<Float> = [];
		for (i in 0...__sampledControls.length)
		{
			var value = __sampledControls[i].value;
			// NaN is never equal, so that the first sample has every value
			sample.push(value == __sampledValues[i] ? Math.NaN : value);
			__sampledValues[i] = value;
		}
		__samples.push(sample);
		if (__samples.length > __maxSamples) __samples.shift();
	}

	// Get & Set Methods
	@:noCompletion private function get_numControls():Int
	{
		return __controls.length;
	}
}
#else
typedef GameInputDevice = flash.ui.GameInputDevice;
#end
