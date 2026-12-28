package;

import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.events.AudioOutputChangeEvent;
import openfl.media.AudioDecoder;
import openfl.media.AudioDeviceManager;
import openfl.media.AudioOutputChangeReason;
import utest.Assert;
import utest.Test;
#if ((lime >= "8.4.0") && !flash)
import lime.media.AudioManager;
import lime.media.AudioOutputDevice;
#end

/**
	Expected values are what Adobe AIR 32 gives on a machine without an audio
	device, except where a test says otherwise.
**/
@:access(openfl.media.AudioDeviceManager)
class AudioDeviceManagerTest extends Test
{
	// AIR has these classes for a SWF of version 32 and later, which Lime's AIR target does not make
	#if (!flash || flash32)
	private function select(index:Int):Int
	{
		try
		{
			AudioDeviceManager.audioDeviceManager.selectedDeviceIndex = index;
		}
		catch (error:RangeError)
		{
			return error.errorID;
		}
		return 0;
	}

	public function test_audioDeviceManager()
	{
		var manager = AudioDeviceManager.audioDeviceManager;
		Assert.notNull(manager);
		Assert.isTrue(manager == AudioDeviceManager.audioDeviceManager);
		#if (flash || ((lime >= "8.4.0") && lime_openal))
		Assert.isTrue(AudioDeviceManager.isSupported);
		#else
		Assert.isFalse(AudioDeviceManager.isSupported);
		#end
	}

	public function test_selectedDeviceIndex()
	{
		var count = AudioDeviceManager.audioDeviceManager.deviceNames.length;
		var index = AudioDeviceManager.audioDeviceManager.selectedDeviceIndex;
		if (count == 0) Assert.equals(0, index);
		else
			Assert.isTrue(index >= 0 && index < count);
		Assert.equals(1125, select(count));
		Assert.equals(1125, select(count + 5));
		Assert.equals(1125, select(-2));
		if (count == 0) Assert.equals(1125, select(-1));
		Assert.equals(index, AudioDeviceManager.audioDeviceManager.selectedDeviceIndex);
	}

	#if ((lime >= "8.4.0") && lime_openal && !flash)
	/**
		Which event tells of what is from the AS3 reference: AIR could not be
		asked without a device.
	**/
	public function test_audioOutputChange()
	{
		var manager = AudioDeviceManager.audioDeviceManager;
		var reasons = [];
		function listener(event:AudioOutputChangeEvent)
		{
			Assert.isTrue(event.target == manager);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			reasons.push((event.reason : String));
		}
		manager.addEventListener(AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE, listener);

		// Nothing is different
		AudioManager.onOutputDeviceChange.dispatch();
		AudioManager.onOutputDevicesChange.dispatch();
		Assert.same([], reasons);

		// Lime tells of both when a device goes, and the listeners are told once
		manager.__deviceNames = ["Gone"].concat(manager.deviceNames);
		AudioManager.onOutputDevicesChange.dispatch();
		AudioManager.onOutputDeviceChange.dispatch();
		Assert.same(["deviceChange"], reasons);
		manager.__deviceIndex = 7;
		AudioManager.onOutputDeviceChange.dispatch();
		Assert.same(["deviceChange", "deviceChange"], reasons);

		if (manager.deviceNames.length > 0 && AudioManager.currentOutputDevice != null)
		{
			reasons = [];
			var index = manager.selectedDeviceIndex;
			Assert.equals(0, select(index));
			Assert.same([], reasons);
			manager.__deviceIndex = 7;
			Assert.equals(0, select(index));
			Assert.same(["userSelection"], reasons);
			Assert.equals(0, select(-1));
			Assert.equals(AudioManager.currentOutputDevice.name, manager.deviceNames[manager.selectedDeviceIndex]);
		}
		manager.removeEventListener(AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE, listener);
	}
	#end

	#if ((lime >= "8.4.0") && neko)
	/**
		With devices that are not there, put in place of Lime's, which only
		Neko allows. AIR could not be asked: the rules are the reference's.
	**/
	public function test_devices()
	{
		var devices = [for (name in ["A", "B", "C"]) new AudioOutputDevice(name, "id " + name)];
		var current = devices[1];
		var chosen = [];
		var saved = [
			for (name in ["get_outputDevices", "get_currentOutputDevice", "setOutputDevice"])
				name => Reflect.field(AudioManager, name)
		];
		Reflect.setField(AudioManager, "get_outputDevices", function() return devices);
		Reflect.setField(AudioManager, "get_currentOutputDevice", function() return current);
		Reflect.setField(AudioManager, "setOutputDevice", function(device:AudioOutputDevice)
		{
			chosen.push(device == null ? "default" : device.name);
			current = device == null ? devices[0] : device;
			// Lime tells of it before the call returns
			AudioManager.onOutputDeviceChange.dispatch();
			return true;
		});

		var manager = new AudioDeviceManager();
		var reasons = [];
		manager.addEventListener(AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE, function(event:AudioOutputChangeEvent) reasons.push((event.reason : String)));
		Assert.equals("A B C", manager.deviceNames.join(" "));
		Assert.equals(1, manager.selectedDeviceIndex);

		function select(index:Int):String
		{
			chosen = [];
			reasons = [];
			try
			{
				manager.selectedDeviceIndex = index;
			}
			catch (error:RangeError)
			{
				return "error " + error.errorID + " " + manager.selectedDeviceIndex;
			}
			return chosen.join(" ") + " " + manager.selectedDeviceIndex + " " + reasons.join(" ");
		}

		// The system's own choice
		current = devices[2];
		AudioManager.onOutputDeviceChange.dispatch();
		Assert.same(["deviceChange"], reasons);
		Assert.equals(2, manager.selectedDeviceIndex);

		Assert.equals("B 1 userSelection", select(1));
		Assert.equals("B 1 ", select(1));
		Assert.equals("A 0 userSelection", select(0));
		Assert.equals("C 2 userSelection", select(2));
		Assert.equals("default 0 userSelection", select(-1));
		Assert.equals("error 1125 0", select(3));
		Assert.equals("error 1125 0", select(-2));

		current = null;
		Assert.equals(0, manager.selectedDeviceIndex);
		// It is told of only after a choice
		reasons = [];
		devices = devices.slice(1);
		current = devices[0];
		AudioManager.onOutputDevicesChange.dispatch();
		Assert.same(["deviceChange"], reasons);

		for (name in saved.keys())
			Reflect.setField(AudioManager, name, saved[name]);
		// For the manager of the other tests, which heard of these devices too
		AudioManager.onOutputDevicesChange.dispatch();
	}
	#end

	public function test_AudioOutputChangeEvent()
	{
		Assert.equals("audioOutputChange", AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE);
		var event = new AudioOutputChangeEvent(AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE);
		Assert.equals("audioOutputChange", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isTrue(event.reason == null);
		event = new AudioOutputChangeEvent("x", true, true, AudioOutputChangeReason.USER_SELECTION);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("userSelection", (event.reason : String));
		// A word of a later version of AIR, for example
		Assert.equals("other", (new AudioOutputChangeEvent("x", false, false, "other").reason : String));

		#if !flash
		// AIR's copy is a plain Event without the reason
		var copy = event.clone();
		Assert.equals("x", copy.type);
		Assert.isTrue(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.equals("userSelection", (copy.reason : String));
		Assert.equals('[AudioOutputChangeEvent type="x" bubbles=true cancelable=true reason="userSelection"]', copy.toString());
		#end
	}

	#end

	public function test_constants()
	{
		Assert.equals("deviceChange", (AudioOutputChangeReason.DEVICE_CHANGE : String));
		Assert.equals("userSelection", (AudioOutputChangeReason.USER_SELECTION : String));
		var reason:AudioOutputChangeReason = "deviceChange";
		Assert.isTrue(reason == AudioOutputChangeReason.DEVICE_CHANGE);
		reason = "userSelection";
		Assert.isTrue(reason == AudioOutputChangeReason.USER_SELECTION);

		var decoders:Array<AudioDecoder> = [
			AudioDecoder.DOLBY_DIGITAL,
			AudioDecoder.DOLBY_DIGITAL_PLUS,
			AudioDecoder.DTS,
			AudioDecoder.DTS_EXPRESS,
			AudioDecoder.DTS_HD_HIGH_RESOLUTION_AUDIO,
			AudioDecoder.DTS_HD_MASTER_AUDIO
		];
		var names = [
			"DolbyDigital",
			"DolbyDigitalPlus",
			"DTS",
			"DTSExpress",
			"DTSHDHighResolutionAudio",
			"DTSHDMasterAudio"
		];
		for (i in 0...names.length)
		{
			Assert.equals(names[i], (decoders[i] : String));
			var decoder:AudioDecoder = names[i];
			Assert.isTrue(decoder == decoders[i]);
		}
	}
}
