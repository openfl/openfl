package;

import openfl.system.System;
import utest.Assert;
import utest.Test;

class SystemTest extends Test
{
	public function test_totalMemory()
	{
		// TODO: Confirm functionality

		var exists = System.totalMemory;

		Assert.notNull(exists);
	}

	#if !flash
	// 0 in AIR 32 as well, and null in later ones
	public function test_processCPUUsage()
	{
		Assert.equals(0, System.processCPUUsage);
	}
	#end

	public function test_exit()
	{
		// TODO: Confirm functionality

		var exists = System.exit;

		Assert.notNull(exists);
	}

	public function test_gc()
	{
		// TODO: Confirm functionality

		var exists = System.gc;

		Assert.notNull(exists);
	}
}
