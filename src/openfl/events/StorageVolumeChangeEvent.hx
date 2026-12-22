package openfl.events;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.filesystem.File;
import openfl.filesystem.StorageVolume;

/**
	The StorageVolumeInfo object dispatches a StorageVolumeChangeEvent object as a
	mass storage volume is mounted or unmounted. There are two types:

	* `StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT`
	* `StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT`

	@see `openfl.filesystem.StorageVolumeInfo`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StorageVolumeChangeEvent extends Event
{
	/**
		The `StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT` constant defines the
		value of the `type` property of the event object as a volume is mounted.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `rootDirectory` | The root directory of the volume. |
		| `storageVolume` | A StorageVolume object for the volume. |
		| `target` | The StorageVolumeInfo object. |
	**/
	public static inline var STORAGE_VOLUME_MOUNT:EventType<StorageVolumeChangeEvent> = "storageVolumeMount";

	/**
		The `StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT` constant defines the
		value of the `type` property of the event object as a volume is unmounted.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `rootDirectory` | The root directory that the volume had. |
		| `storageVolume` | `null` |
		| `target` | The StorageVolumeInfo object. |
	**/
	public static inline var STORAGE_VOLUME_UNMOUNT:EventType<StorageVolumeChangeEvent> = "storageVolumeUnmount";

	/**
		The root directory of the volume. For a `storageVolumeUnmount` event it no
		longer exists.
	**/
	public var rootDirectory(default, null):File;

	/**
		What is known of the volume that was mounted. For a `storageVolumeUnmount`
		event this is `null`.
	**/
	public var storageVolume(default, null):StorageVolume;

	/**
		Creates a StorageVolumeChangeEvent object.

		@param type       The type of the event.
		@param bubbles    Whether the event bubbles.
		@param cancelable Whether the event can be canceled.
		@param path       The root directory of the volume.
		@param volume     The volume that was mounted.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, path:File = null, volume:StorageVolume = null)
	{
		super(type, bubbles, cancelable);

		rootDirectory = path;
		storageVolume = volume;
	}

	public override function clone():StorageVolumeChangeEvent
	{
		var event = new StorageVolumeChangeEvent(type, bubbles, cancelable, rootDirectory, storageVolume);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("StorageVolumeChangeEvent", ["type", "bubbles", "cancelable", "rootDirectory", "storageVolume"]);
	}
}
#else
#if air
typedef StorageVolumeChangeEvent = flash.events.StorageVolumeChangeEvent;
#end
#end
