package;

import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.events.AudioOutputChangeEvent;
import openfl.media.AudioDecoder;
import openfl.media.AudioDeviceManager;
import openfl.media.AudioOutputChangeReason;
import utest.Assert;
import utest.Test;
#if (lime >= "8.4.0" && !flash)
import lime.media.AudioManager;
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
		#if (flash || (lime >= "8.4.0" && lime_openal))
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

	#if (lime >= "8.4.0" && lime_openal && !flash)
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

	public function test_AudioOutputChangeEvent()
	{
		Assert.equals("audioOutputChange", AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE);
		var event = new AudioOutputChangeEvent(AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE);
		Assert.equals("audioOutputChange", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull((event.reason : String));
		event = new AudioOutputChangeEvent("x", true, true, AudioOutputChangeReason.USER_SELECTION);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("userSelection", (event.reason : String));

		#if !flash
		// AIR's copy is a plain Event without the reason
		var copy = event.clone();
		Assert.equals("x", copy.type);
		Assert.isTrue(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.equals("userSelection", (copy.reason : String));
		Assert.equals(0, copy.toString().indexOf('[AudioOutputChangeEvent type="x" bubbles=true cancelable=true reason='));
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
