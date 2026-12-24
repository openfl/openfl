package openfl.media;

#if !flash
import openfl.errors.RangeError;
import openfl.events.AudioOutputChangeEvent;
import openfl.events.EventDispatcher;
#if (lime >= "8.4.0")
import lime.media.AudioManager;
#end

/**
	The AudioDeviceManager class lists the devices that can play sound, and
	chooses the one that plays the sound of the application. There is one
	object of it, in the `AudioDeviceManager.audioDeviceManager` property.

	_OpenFL target support:_ This feature is supported on native targets, with
	Lime 8.4 or newer. Everywhere else `AudioDeviceManager.isSupported` is
	`false`, no devices are listed, and the browser or the system chooses.

	@event audioOutputChange Dispatched when a device was added or removed, or
							 sound plays through another one.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class AudioDeviceManager extends EventDispatcher
{
	/**
		The AudioDeviceManager object.
	**/
	public static var audioDeviceManager(get, never):AudioDeviceManager;

	/**
		Whether the devices can be listed and chosen. It is `true` as well when
		the machine has none.
	**/
	public static var isSupported(get, never):Bool;

	@:noCompletion private static var __audioDeviceManager:AudioDeviceManager;

	/**
		The names of the devices that can play sound. The array is a new one
		each time.
	**/
	public var deviceNames(get, never):Array<String>;

	/**
		The index in `AudioDeviceManager.deviceNames` of the device that plays
		the sound of the application, or 0 when there is none.

		Setting it moves the sound to that device, sounds that are playing
		too. -1 leaves the choice to the system, and follows it.

		@throws RangeError There is no device with that index.
	**/
	public var selectedDeviceIndex(get, set):Int;

	// What the last event told of
	@:noCompletion private var __deviceNames:Array<String>;
	@:noCompletion private var __deviceIndex:Int;
	@:noCompletion private var __selecting:Bool = false;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(AudioDeviceManager, {
			"audioDeviceManager": {get: function() return AudioDeviceManager.get_audioDeviceManager()},
			"isSupported": {get: function() return AudioDeviceManager.get_isSupported()}
		});
		untyped Object.defineProperties(AudioDeviceManager.prototype, {
			"deviceNames": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_deviceNames (); }")},
			"selectedDeviceIndex": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_selectedDeviceIndex (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_selectedDeviceIndex (v); }")
			}
		});
	}
	#end

	@:noCompletion private function new()
	{
		super();

		__deviceNames = deviceNames;
		__deviceIndex = selectedDeviceIndex;

		#if (lime >= "8.4.0")
		AudioManager.onOutputDeviceChange.add(audioManager_onChange);
		AudioManager.onOutputDevicesChange.add(audioManager_onChange);
		#end
	}

	// Lime tells of a device that was lost and of the one that took its place one after the other, which is one change here
	@:noCompletion private function __dispatchChange(reason:AudioOutputChangeReason):Void
	{
		var names = deviceNames;
		var index = selectedDeviceIndex;

		if (index == __deviceIndex && names.join("\n") == __deviceNames.join("\n")) return;

		__deviceNames = names;
		__deviceIndex = index;
		dispatchEvent(new AudioOutputChangeEvent(AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE, false, false, reason));
	}

	// Event Handlers
	@:noCompletion private function audioManager_onChange():Void
	{
		if (!__selecting) __dispatchChange(AudioOutputChangeReason.DEVICE_CHANGE);
	}

	// Get & Set Methods
	@:noCompletion private static function get_audioDeviceManager():AudioDeviceManager
	{
		if (__audioDeviceManager == null)
		{
			__audioDeviceManager = new AudioDeviceManager();
		}

		return __audioDeviceManager;
	}

	@:noCompletion private static function get_isSupported():Bool
	{
		#if ((lime >= "8.4.0") && lime_openal)
		return true;
		#else
		return false;
		#end
	}

	@:noCompletion private function get_deviceNames():Array<String>
	{
		#if (lime >= "8.4.0")
		return [for (device in AudioManager.outputDevices) device.name];
		#else
		return [];
		#end
	}

	@:noCompletion private function get_selectedDeviceIndex():Int
	{
		#if (lime >= "8.4.0")
		var current = AudioManager.currentOutputDevice;
		if (current == null) return 0;

		var devices = AudioManager.outputDevices;
		for (i in 0...devices.length)
		{
			if (devices[i].id == current.id) return i;
		}
		#end
		return 0;
	}

	@:noCompletion private function set_selectedDeviceIndex(value:Int):Int
	{
		var count = deviceNames.length;

		if (count == 0 || value < -1 || value >= count)
		{
			throw new RangeError("Error #1125: The index " + value + " is out of range " + count + ".", 1125);
		}

		#if (lime >= "8.4.0")
		__selecting = true;
		AudioManager.setOutputDevice(value == -1 ? null : AudioManager.outputDevices[value]);
		__selecting = false;
		__dispatchChange(AudioOutputChangeReason.USER_SELECTION);
		#end

		return selectedDeviceIndex;
	}
}
#else
typedef AudioDeviceManager = flash.media.AudioDeviceManager;
#end
