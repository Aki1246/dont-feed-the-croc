import XCTest

final class Tests: XCTestCase {
    private func photo(_ nom: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = nom
        a.lifetime = .keepAlways
        add(a)
    }

    /// Touche l'endroit lui-même : le décor bouge tout le temps, et « tap » attend un écran immobile.
    private func toucher(_ e: XCUIElement) {
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    func testJouerReglerRelancer() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]
        app.launch()
        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 30))
        let reglages = web.buttons["Réglages"]
        XCTAssertTrue(reglages.waitForExistence(timeout: 30))
        sleep(4)
        photo("1-accueil")

        // Couper la musique
        toucher(reglages)
        let musique = web.switches["Musique"]
        XCTAssertTrue(musique.waitForExistence(timeout: 40))
        XCTAssertEqual(musique.value as? String, "1")
        XCTAssertTrue(web.switches["Vibrations"].exists)
        toucher(musique)
        sleep(1)
        XCTAssertEqual(musique.value as? String, "0")
        photo("2-reglages")
        toucher(web.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Confidentialité'")).firstMatch)
        XCTAssertTrue(web.links["Politique complète"].waitForExistence(timeout: 40))
        photo("2b-confidentialite")
        toucher(web.buttons.matching(NSPredicate(format: "label == 'Fermer'")).allElementsBoundByIndex.last!)
        sleep(1)
        toucher(web.buttons["Fermer"])
        sleep(1)

        // Jouer une partie jusqu'à la chute
        let doigt = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        doigt.press(forDuration: 0.7)
        photo("3-jeu")
        XCTAssertTrue(web.buttons["Rejouer"].waitForExistence(timeout: 60))
        sleep(1)
        photo("4-fin")

        // Écrire son nom dans le classement avec le clavier de l'iPhone
        // (à la fin d'une partie, le nom n'est demandé qu'à partir de la 3e partie ou de 5 fleurs)
        toucher(web.buttons["Classement"].firstMatch)
        sleep(1)
        let nom = web.textFields.firstMatch
        XCTAssertTrue(nom.waitForExistence(timeout: 40))
        toucher(nom)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 40))
        photo("4b-clavier")
        app.typeText("Lea")
        sleep(1)
        XCTAssertEqual(nom.value as? String, "Lea")
        toucher(web.buttons["Fermer"])
        sleep(1)
        XCTAssertTrue(web.buttons["Rejouer"].exists)

        // Partager : la feuille du téléphone s'ouvre
        toucher(web.buttons["Partager mon score"])
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 60))
        photo("4c-partage")

        // Relancer : le réglage doit être gardé
        app.terminate()
        app.launch()
        XCTAssertTrue(reglages.waitForExistence(timeout: 30))

        // Après une première partie, le cadeau du jour s'ouvre
        let merci = web.buttons["Merci !"]
        XCTAssertTrue(merci.waitForExistence(timeout: 40))
        sleep(1)
        photo("5a-cadeau")
        toucher(merci)
        sleep(1)
        toucher(reglages)
        XCTAssertTrue(musique.waitForExistence(timeout: 40))
        XCTAssertEqual(musique.value as? String, "0")
        photo("5-relance")
    }
}
