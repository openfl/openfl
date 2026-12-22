package openfl.filesystem;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.events.EventDispatcher;
import openfl.events.EventType;
import openfl.events.StorageVolumeChangeEvent;
import openfl.Vector;
#if (lime >= "8.4.0")
import lime.system.StorageVolume as LimeStorageVolume;
#end

/**
	The StorageVolumeInfo object dispatches a StorageVolumeChangeEvent object as a
	mass storage volume is mounted or unmounted, and lists the volumes that are
	mounted. The `StorageVolumeInfo.storageVolumeInfo` static property holds the
	only object of the class.

	_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0 or
	later, on Windows, macOS or Linux. On Linux, network shares are not listed.

	@event storageVolumeMount   Dispatched when a volume has been mounted.
	@event storageVolumeUnmount Dispatched when a volume has been unmounted.
	@see `openfl.filesystem.StorageVolume`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StorageVolumeInfo extends EventDispatcher
{
	/**
		Whether the volumes can be listed on this system.
	**/
	public static var isSupported(get, never):Bool;

	/**
		The only object of the class.
	**/
	public static var storageVolumeInfo(get, never):StorageVolumeInfo;

	@:noCompletion private static var __storageVolumeInfo:StorageVolumeInfo;

	#if (lime >= "8.4.0")
	@:noCompletion private var __watchingMount:Bool = false;
	@:noCompletion private var __watchingUnmount:Bool = false;
	#end

	@:noCompletion private function new()
	{
		super();
	}

	override public function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		super.addEventListener(type, listener, useCapture, priority, useWeakReference);

		#if (lime >= "8.4.0")
		// Lime compares the volumes once a second from here on
		if (!__watchingMount && hasEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT))
		{
			__watchingMount = true;
			LimeStorageVolume.onMount.add(volume_onMount);
		}

		if (!__watchingUnmount && hasEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT))
		{
			__watchingUnmount = true;
			LimeStorageVolume.onUnmount.add(volume_onUnmount);
		}
		#end
	}

	/**
		Lists the volumes that are mounted, each as a new StorageVolume object.

		@return The volumes, or an empty Vector where they cannot be listed.
	**/
	public function getStorageVolumes():Vector<StorageVolume>
	{
		var volumes = new Vector<StorageVolume>();
		#if (lime >= "8.4.0")
		for (volume in LimeStorageVolume.getVolumes()) volumes.push(__createStorageVolume(volume));
		#end
		return volumes;
	}

	override public function removeEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false):Void
	{
		super.removeEventListener(type, listener, useCapture);

		#if (lime >= "8.4.0")
		if (__watchingMount && !hasEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT))
		{
			__watchingMount = false;
			LimeStorageVolume.onMount.remove(volume_onMount);
		}

		if (__watchingUnmount && !hasEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT))
		{
			__watchingUnmount = false;
			LimeStorageVolume.onUnmount.remove(volume_onUnmount);
		}
		#end
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __createStorageVolume(volume:LimeStorageVolume):StorageVolume
	{
		// Lime gives a volume without a name that of its drive or root directory
		var root = volume.rootDirectory;
		var name = volume.name;
		if (name == root || name == volume.drive || name + "\\" == root) name = null;

		return new StorageVolume(new File(root), name, volume.isWritable, volume.isRemovable, volume.fileSystemType, volume.drive);
	}
	#end

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return LimeStorageVolume.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private static function get_storageVolumeInfo():StorageVolumeInfo
	{
		if (__storageVolumeInfo == null) __storageVolumeInfo = new StorageVolumeInfo();
		return __storageVolumeInfo;
	}

	#if (lime >= "8.4.0")
	// Event Handlers
	@:noCompletion private function volume_onMount(volume:LimeStorageVolume):Void
	{
		var storageVolume = __createStorageVolume(volume);
		dispatchEvent(new StorageVolumeChangeEvent(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT, false, false, storageVolume.rootDirectory, storageVolume));
	}

	@:noCompletion private function volume_onUnmount(volume:LimeStorageVolume):Void
	{
		dispatchEvent(new StorageVolumeChangeEvent(StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT, false, false, new File(volume.rootDirectory)));
	}
	#end
}
#else
#if air
typedef StorageVolumeInfo = flash.filesystem.StorageVolumeInfo;
#end
#end
