package;

import openfl.errors.ArgumentError;
import openfl.sensors.Accelerometer;
import utest.Assert;
import utest.Test;

class AccelerometerTest extends Test
{
	public function test_muted()
	{
		// Without a sensor there is no access either
		var accelerometer = new Accelerometer();
		Assert.equals(!Accelerometer.isSupported, accelerometer.muted);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var accelerometer = new Accelerometer();
		Assert.notNull(accelerometer);
	}

	public function test_setRequestedUpdateInterval()
	{
		var accelerometer = new Accelerometer();
		accelerometer.setRequestedUpdateInterval(0);
		accelerometer.setRequestedUpdateInterval(50);
		var message = null;
		try
		{
			accelerometer.setRequestedUpdateInterval(-1);
		}
		catch (error:ArgumentError)
		{
			message = error.errorID + " " + error.message;
		}
		Assert.equals("1508 Error #1508: The value specified for argument interval is invalid.", message);
	}

	public function test_isSupported()
	{
		// TODO: Confirm functionality

		var exists = Accelerometer.isSupported;

		Assert.notNull(exists);
	}
}
