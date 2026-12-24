package;

#if (sys || air)
import openfl.events.StorageVolumeChangeEvent;
import openfl.filesystem.File;
import openfl.filesystem.StorageVolume;
import openfl.filesystem.StorageVolumeInfo;
import utest.Assert;
import utest.Test;
#if (!flash && lime >= "8.4.0")
import lime.system.StorageVolume as LimeStorageVolume;
#end

/**
	What is expected is what AIR 32 gives on Windows.
**/
#if (!flash && lime >= "8.4.0")
@:access(lime.system.StorageVolume)
#end
class StorageVolumeTest extends Test
{
	public function test_storageVolume():Void
	{
		var root = File.userDirectory;
		var volume = new StorageVolume(root, "name", true, false, "NTFS", "C");
		Assert.equals(root, volume.rootDirectory);
		Assert.equals("name", volume.name);
		Assert.isTrue(volume.isWritable);
		Assert.isFalse(volume.isRemovable);
		Assert.equals("NTFS", volume.fileSystemType);
		Assert.equals("C", volume.drive);
		Assert.equals("[object StorageVolume]", Std.string(volume));

		volume = new StorageVolume(null, null, false, true, null, null);
		Assert.isNull(volume.rootDirectory);
		Assert.isNull(volume.name);
		Assert.isFalse(volume.isWritable);
		Assert.isTrue(volume.isRemovable);
		Assert.isNull(volume.fileSystemType);
		Assert.isNull(volume.drive);
	}

	public function test_storageVolumeInfo():Void
	{
		var info = StorageVolumeInfo.storageVolumeInfo;
		Assert.notNull(info);
		Assert.equals(info, StorageVolumeInfo.storageVolumeInfo);
		#if (flash || ((lime >= "8.4.0") && !mobile))
		Assert.isTrue(StorageVolumeInfo.isSupported);
		#else
		Assert.isFalse(StorageVolumeInfo.isSupported);
		Assert.equals(0, info.getStorageVolumes().length);
		#end
	}

	public function test_getStorageVolumes():Void
	{
		if (!StorageVolumeInfo.isSupported)
		{
			Assert.pass();
			return;
		}

		var volumes = StorageVolumeInfo.storageVolumeInfo.getStorageVolumes();
		Assert.isFalse(volumes.fixed);
		Assert.isTrue(volumes.length > 0);
		Assert.notEquals(volumes[0], StorageVolumeInfo.storageVolumeInfo.getStorageVolumes()[0]);

		var isWindows = #if sys Sys.systemName() == "Windows" #else true #end;
		for (volume in volumes)
		{
			Assert.isTrue(volume.rootDirectory.exists);
			Assert.isTrue(volume.fileSystemType.length > 0);
			if (isWindows) Assert.equals(volume.drive, volume.rootDirectory.nativePath.charAt(0));
			else Assert.isNull(volume.drive);
			// A volume without a name has null, not its drive
			Assert.isTrue(volume.name == null || volume.name.indexOf(":") == -1, volume.name);
		}
	}

	#if (!flash && lime >= "8.4.0")
	private function createVolume(root:String, name:String, drive:String):LimeStorageVolume
	{
		var volume = Type.createEmptyInstance(LimeStorageVolume);
		volume.rootDirectory = root;
		volume.name = name;
		volume.drive = drive;
		volume.fileSystemType = "FAT32";
		volume.isRemovable = true;
		volume.isWritable = false;
		return volume;
	}

	public function test_events():Void
	{
		// No drive can be plugged in here, so the test does what Lime does then
		var info = @:privateAccess new StorageVolumeInfo();
		var events:Array<StorageVolumeChangeEvent> = [];
		var note = function(event:StorageVolumeChangeEvent) events.push(event);
		info.addEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT, note);
		info.addEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT, note);
		// A second listener brings no second event
		var count = 0;
		var countEvent = function(event:StorageVolumeChangeEvent) count++;
		info.addEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT, countEvent);

		LimeStorageVolume.onMount.dispatch(createVolume("/media/usb", "USB", "E"));
		Assert.equals(1, events.length);
		Assert.equals(1, count);
		Assert.equals("storageVolumeMount", events[0].type);
		Assert.isFalse(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);
		Assert.equals(info, events[0].target);
		Assert.equals("/media/usb", events[0].rootDirectory.url.substr(-10));
		Assert.equals(events[0].rootDirectory, events[0].storageVolume.rootDirectory);
		Assert.equals("USB", events[0].storageVolume.name);
		Assert.equals("E", events[0].storageVolume.drive);
		Assert.equals("FAT32", events[0].storageVolume.fileSystemType);
		Assert.isTrue(events[0].storageVolume.isRemovable);
		Assert.isFalse(events[0].storageVolume.isWritable);

		LimeStorageVolume.onUnmount.dispatch(createVolume("/media/usb", "USB", "E"));
		Assert.equals(2, events.length);
		Assert.equals("storageVolumeUnmount", events[1].type);
		Assert.isFalse(events[1].bubbles);
		Assert.isFalse(events[1].cancelable);
		Assert.equals("/media/usb", events[1].rootDirectory.url.substr(-10));
		// The reference: there is no volume any more
		Assert.isNull(events[1].storageVolume);

		info.removeEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT, note);
		LimeStorageVolume.onMount.dispatch(createVolume("/media/usb", "USB", "E"));
		Assert.equals(2, events.length);
		Assert.equals(2, count);
		info.removeEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT, countEvent);
		info.removeEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT, note);
		// Lime stops comparing the volumes when nothing listens
		Assert.isFalse(LimeStorageVolume.onMount.has(@:privateAccess info.volume_onMount));
		Assert.isFalse(LimeStorageVolume.onUnmount.has(@:privateAccess info.volume_onUnmount));

		// Listeners can come back, and one that goes leaves the others
		events = [];
		count = 0;
		for (type in [StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT, StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT])
		{
			info.addEventListener(type, note);
			info.addEventListener(type, countEvent);
			info.removeEventListener(type, note);
		}
		LimeStorageVolume.onMount.dispatch(createVolume("/media/usb", "USB", "E"));
		LimeStorageVolume.onUnmount.dispatch(createVolume("/media/usb", "USB", "E"));
		Assert.equals(0, events.length);
		Assert.equals(2, count);
		info.removeEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT, countEvent);
		info.removeEventListener(StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT, countEvent);
	}

	public function test_nameOfAVolumeWithoutOne():Void
	{
		var info = StorageVolumeInfo.storageVolumeInfo;
		var name = function(root:String, name:String, drive:String):String
		{
			return @:privateAccess info.__createStorageVolume(createVolume(root, name, drive)).name;
		};
		// On Windows Lime gives the drive, and elsewhere the mount point
		Assert.isNull(name("E:\\", "E:", "E"));
		Assert.isNull(name("E:\\", "E:\\", "E"));
		Assert.isNull(name("/media/usb", "/media/usb", null));
		Assert.equals("E", name("F:\\", "E", "F"));
		Assert.equals("usb", name("/media/usb", "usb", null));
	}
	#end

	public function test_event():Void
	{
		var event = new StorageVolumeChangeEvent(StorageVolumeChangeEvent.STORAGE_VOLUME_MOUNT);
		Assert.equals("storageVolumeMount", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.rootDirectory);
		Assert.isNull(event.storageVolume);
		Assert.equals('[StorageVolumeChangeEvent type="storageVolumeMount" bubbles=false cancelable=false rootDirectory=null storageVolume=null]',
			event.toString());
		Assert.equals("storageVolumeUnmount", Std.string(StorageVolumeChangeEvent.STORAGE_VOLUME_UNMOUNT));
	}

	public function test_cloneOfAnEvent():Void
	{
		var root = File.userDirectory;
		var volume = new StorageVolume(root, "name", true, false, "NTFS", "C");
		var event = new StorageVolumeChangeEvent("test", true, true, root, volume);
		var clone:StorageVolumeChangeEvent = cast event.clone();
		Assert.equals("test", clone.type);
		Assert.isTrue(clone.bubbles);
		Assert.isTrue(clone.cancelable);
		Assert.equals(root, clone.rootDirectory);
		Assert.equals(volume, clone.storageVolume);
		Assert.equals('[StorageVolumeChangeEvent type="test" bubbles=true cancelable=true rootDirectory=[object File] storageVolume=[object StorageVolume]]',
			clone.toString());
	}
}
#end
