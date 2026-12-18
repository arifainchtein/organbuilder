import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;

import org.json.JSONObject;

import com.teleonome.framework.fertilizer.Birth;
import com.teleonome.framework.fertilizer.FertilizationResult;
import com.teleonome.framework.fertilizer.FertilizerEngine;

/**
 * Genesis: names the Egg and fertilizes it with sperms, the same steps the factory takes (framework Birth and
 * FertilizerEngine), with no build: Java runs this file as it is, with an organ jar that holds the framework.
 *
 *   java -cp TeleonomeHypothalamus.jar Genesis.java <Egg.denome> <Name> <Teleonome.denome out> [sperm ...]
 *
 * Exit 0 = written; anything else = not written, and why on stderr.
 */
public class Genesis {
	public static void main(String[] a) throws Exception {
		if (a.length < 3) {
			System.err.println("usage: java -cp TeleonomeHypothalamus.jar Genesis.java <Egg.denome> <Name> <out.denome> [sperm ...]");
			System.exit(2);
		}
		JSONObject egg = new JSONObject(new String(Files.readAllBytes(Paths.get(a[0])), StandardCharsets.UTF_8));
		Birth.Result born = Birth.name(egg, a[1]);
		if (!born.ok) {
			System.err.println("Birth failed: " + born.failure);
			System.exit(1);
		}
		System.out.println("Named " + a[1] + ": " + born.namesRenamed + " names, " + born.pointersRenamed + " pointers, " + born.valuesRenamed + " values");
		JSONObject denome = born.denome;
		for (int i = 3; i < a.length; i++) {
			JSONObject sperm = new JSONObject(new String(Files.readAllBytes(Paths.get(a[i])), StandardCharsets.UTF_8));
			FertilizationResult r = FertilizerEngine.fertilize(denome, sperm);
			for (String m : r.messages) System.out.println("  " + m);
			if (!r.ok) {
				System.err.println("Fertilization with " + a[i] + " failed: " + r.failure);
				for (int k = 0; k < r.introducedProblems.length(); k++) System.err.println("  " + r.introducedProblems.get(k));
				System.exit(1);
			}
			denome = r.denome;
		}
		Files.write(Paths.get(a[2]), denome.toString(4).getBytes(StandardCharsets.UTF_8));
		System.out.println("Wrote " + a[2]);
	}
}
