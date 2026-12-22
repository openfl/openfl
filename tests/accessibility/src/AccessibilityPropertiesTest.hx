package;

import openfl.accessibility.AccessibilityProperties;
import openfl.display.Sprite;
import openfl.errors.IllegalOperationError;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class AccessibilityPropertiesTest extends Test
{
	public function test_new_()
	{
		var properties = new AccessibilityProperties();
		Assert.equals("", properties.name);
		Assert.equals("", properties.description);
		Assert.equals("", properties.shortcut);
		Assert.isFalse(properties.silent);
		Assert.isFalse(properties.forceSimple);
		Assert.isFalse(properties.noAutoLabeling);
	}

	public function test_values()
	{
		var properties = new AccessibilityProperties();
		properties.name = "a";
		properties.description = "b";
		properties.shortcut = "c";
		properties.silent = true;
		properties.forceSimple = true;
		properties.noAutoLabeling = true;
		Assert.equals("a", properties.name);
		Assert.equals("b", properties.description);
		Assert.equals("c", properties.shortcut);
		Assert.isTrue(properties.silent);
		Assert.isTrue(properties.forceSimple);
		Assert.isTrue(properties.noAutoLabeling);

		properties.name = null;
		Assert.isNull(properties.name);
	}

	public function test_displayObject()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.accessibilityProperties);

		var properties = new AccessibilityProperties();
		sprite.accessibilityProperties = properties;
		Assert.equals(properties, sprite.accessibilityProperties);
		properties.name = "changed";
		Assert.equals("changed", sprite.accessibilityProperties.name);
		Assert.isNull(new Sprite().accessibilityProperties);

		sprite.accessibilityProperties = null;
		Assert.isNull(sprite.accessibilityProperties);
	}

	public function test_stage()
	{
		if (Lib.current == null || Lib.current.stage == null)
		{
			Assert.pass("There is no stage");
			return;
		}

		var stage = Lib.current.stage;
		for (value in [new AccessibilityProperties(), null])
		{
			try
			{
				stage.accessibilityProperties = value;
				Assert.fail("no error");
			}
			catch (error:IllegalOperationError)
			{
				Assert.equals(2071, error.errorID);
				Assert.equals("Error #2071: The Stage class does not implement this property or method.", error.message);
			}
		}
		Assert.isNull(stage.accessibilityProperties);
	}
}
