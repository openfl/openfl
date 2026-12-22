package;

import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.system.ApplicationDomain;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.Lib;
import utest.Assert;
import utest.Test;
import Type.ValueType;

// Every value here is what AIR 32 (air-oracle) gives for the same operation.
class ApplicationDomainTest extends Test
{
	public function teardown():Void
	{
		ApplicationDomain.currentDomain.domainMemory = null;
	}

	public function test_minDomainMemoryLength()
	{
		Assert.equals(1024, ApplicationDomain.MIN_DOMAIN_MEMORY_LENGTH);
	}

	public function test_domainMemoryStartsNull()
	{
		Assert.isNull(ApplicationDomain.currentDomain.domainMemory);
		Assert.isNull(new ApplicationDomain().domainMemory);
	}

	public function test_domainMemoryLength()
	{
		var domain = ApplicationDomain.currentDomain;

		// shorter than the minimum: Error #1504, and domainMemory stays as it was
		assertError(Error, 1504, "Error #1504: End of file.", function() domain.domainMemory = bytes(0));
		assertError(Error, 1504, "Error #1504: End of file.", function() domain.domainMemory = bytes(1023));
		Assert.isNull(domain.domainMemory);

		var memory = bytes(1024);
		domain.domainMemory = memory;
		Assert.equals(memory, domain.domainMemory);
		assertError(Error, 1504, "Error #1504: End of file.", function() domain.domainMemory = bytes(1023));
		Assert.equals(memory, ApplicationDomain.currentDomain.domainMemory);

		domain.domainMemory = bytes(1025);
		Assert.equals(1025, domain.domainMemory.length);

		domain.domainMemory = null;
		Assert.isNull(domain.domainMemory);
	}

	public function test_domainMemoryIsTheByteArray()
	{
		var memory = bytes(1024);
		memory.writeUTFBytes("abc");
		var endian = memory.endian;
		ApplicationDomain.currentDomain.domainMemory = memory;

		// the position and the endian are left as they were
		Assert.equals(3, memory.position);
		Assert.equals(endian, memory.endian);

		// a later change of the length is seen
		memory.length = 4096;
		Assert.equals(4096, ApplicationDomain.currentDomain.domainMemory.length);
		memory.length = 2000;
		Assert.equals(2000, ApplicationDomain.currentDomain.domainMemory.length);
	}

	public function test_domainMemoryKeepsItsMinimumLength()
	{
		var memory = bytes(2048);
		ApplicationDomain.currentDomain.domainMemory = memory;

		memory.length = 1024;
		Assert.equals(1024, memory.length);
		assertError(RangeError, 1506, "Error #1506: The specified range is invalid.", function() memory.length = 1023);
		assertError(RangeError, 1506, "Error #1506: The specified range is invalid.", function() memory.length = 0);
		assertError(RangeError, 1506, "Error #1506: The specified range is invalid.", function() memory.clear());
		Assert.equals(1024, memory.length);

		// once it is no longer domain memory, it is a ByteArray as any other
		ApplicationDomain.currentDomain.domainMemory = null;
		memory.length = 10;
		Assert.equals(10, memory.length);
		memory.clear();
		Assert.equals(0, memory.length);

		// a ByteArray that is not domain memory shrinks freely while another one is
		ApplicationDomain.currentDomain.domainMemory = bytes(1024);
		var other = bytes(2048);
		other.length = 1;
		Assert.equals(1, other.length);
		other.clear();
		Assert.equals(0, other.length);
	}

	public function test_otherDomains()
	{
		// only the current domain holds domain memory: on another domain a set changes nothing, with no check
		var fresh = new ApplicationDomain();
		fresh.domainMemory = bytes(4096);
		Assert.isNull(fresh.domainMemory);
		fresh.domainMemory = bytes(10);
		Assert.isNull(fresh.domainMemory);

		var child = new ApplicationDomain(ApplicationDomain.currentDomain);
		child.domainMemory = bytes(4096);
		Assert.isNull(child.domainMemory);
		Assert.isNull(ApplicationDomain.currentDomain.domainMemory);

		// nor does another domain read the current domain's memory
		var memory = bytes(2048);
		ApplicationDomain.currentDomain.domainMemory = memory;
		Assert.isNull(child.domainMemory);
		Assert.isNull(fresh.domainMemory);
		Assert.equals(memory, ApplicationDomain.currentDomain.domainMemory);
	}

	public function test_getQualifiedDefinitionNames()
	{
		var domain = ApplicationDomain.currentDomain;
		var names = domain.getQualifiedDefinitionNames();
		Assert.isTrue(names.indexOf("ApplicationDomainTest") > -1);

		var missing:Array<String> = [];
		for (name in names)
		{
			if (!domain.hasDefinition(name)) missing.push(name);
		}
		Assert.same([], missing);

		#if !flash
		// AIR has "::" before the class, as in its getQualifiedClassName(), which OpenFL's has not
		Assert.isTrue(names.indexOf("openfl.system.ApplicationDomain") > -1);
		Assert.equals("openfl.system.ApplicationDomain", Lib.getQualifiedClassName(domain));

		// a Haxe enum is no class
		Assert.equals(-1, names.indexOf(Type.getEnumName(ValueType)));

		var unsorted = 0;
		for (i in 1...names.length)
		{
			if (names[i - 1] >= names[i]) unsorted++;
		}
		Assert.equals(0, unsorted);

		// AIR throws a TypeError here, since it finds no SWF file in the domain
		Assert.equals(0, new ApplicationDomain().getQualifiedDefinitionNames().length);
		#end
	}

	private static function bytes(length:Int):ByteArray
	{
		var bytes = new ByteArray();
		bytes.length = length;
		return bytes;
	}

	private static function assertError(type:Class<Dynamic>, id:Int, message:String, f:Void->Void, ?pos:haxe.PosInfos):Void
	{
		try
		{
			f();
		}
		catch (e:Error)
		{
			Assert.isOfType(e, type, pos);
			Assert.equals(id, e.errorID, pos);
			Assert.equals(message, e.message, pos);
			return;
		}

		Assert.fail("no error #" + id, pos);
	}
}
