import Capacitor
import Foundation
import Sahha

/**
 * Please read the Capacitor iOS Plugin Development Guide
 * here: https://capacitorjs.com/docs/plugins/ios
 */

@objc(SahhaPlugin)
public class SahhaPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "SahhaPlugin"
    public let jsName = "Sahha"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "configure", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "isAuthenticated", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "authenticate", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "authenticateToken", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "deauthenticate", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getProfileToken", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getDemographic", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "postDemographic", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getSensorStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "enableSensors", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openAppSettings", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getScores", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getBiomarkers", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getStats", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getSamples", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "postSensorData", returnType: CAPPluginReturnPromise),
    ]

    private func encodeJson<T: Encodable>(_ value: T) throws -> String {
        let jsonData = try JSONEncoder().encode(value)
        if let jsonString = String(data: jsonData, encoding: .utf8) {
            return jsonString
        } else {
            throw EncodingError.invalidValue(
                value,
                EncodingError.Context(codingPath: [], debugDescription: "Unable to encode value"))
        }
    }

    @objc func configure(_ call: CAPPluginCall) {
        guard let settings = call.getObject("settings") else {
            call.reject("Sahha configure settings parameter is missing")
            return
        }

        guard let environment = settings["environment"] as? String,
            let sahhaEnvironment = SahhaEnvironment(rawValue: environment)
        else {
            call.reject("Sahha configure settings environment parameter is missing")
            return
        }
        var sahhaSettings = SahhaSettings(environment: sahhaEnvironment)
        sahhaSettings.framework = .capacitor

        Sahha.configure(sahhaSettings) {
            call.resolve([
                "success": true
            ])
        }
    }

    @objc func isAuthenticated(_ call: CAPPluginCall) {
        call.resolve([
            "success": Sahha.isAuthenticated
        ])
    }

    @objc func authenticate(_ call: CAPPluginCall) {
        guard let appId = call.getString("appId") else {
            call.reject("Sahha authenticate appId parameter is missing")
            return
        }
        guard let appSecret = call.getString("appSecret") else {
            call.reject("Sahha authenticate appSecret parameter is missing")
            return
        }
        guard let externalId = call.getString("externalId") else {
            call.reject("Sahha authenticate externalId parameter is missing")
            return
        }

        Sahha.authenticate(appId: appId, appSecret: appSecret, externalId: externalId) {
            error, success in
            if let error = error {
                call.reject(error)
            } else {
                call.resolve([
                    "success": success
                ])
            }
        }
    }

    @objc func authenticateToken(_ call: CAPPluginCall) {
        guard let profileToken = call.getString("profileToken") else {
            call.reject("Sahha authenticateToken profileToken parameter is missing")
            return
        }
        guard let refreshToken = call.getString("refreshToken") else {
            call.reject("Sahha authenticateToken refreshToken parameter is missing")
            return
        }

        Sahha.authenticate(profileToken: profileToken, refreshToken: refreshToken) {
            error, success in
            if let error = error {
                call.reject(error)
            } else {
                call.resolve([
                    "success": success
                ])
            }
        }
    }

    @objc func deauthenticate(_ call: CAPPluginCall) {
        Sahha.deauthenticate { error, success in
            if let error = error {
                call.reject(error)
            } else {
                call.resolve([
                    "success": success
                ])
            }
        }
    }

    @objc func getProfileToken(_ call: CAPPluginCall) {
        if let token = Sahha.profileToken {
            call.resolve(["profileToken": token])
        } else {
            call.reject("No profile token found")
        }
    }

    @objc func getDemographic(_ call: CAPPluginCall) {
        Sahha.getDemographic { error, value in
            if let error = error {
                call.reject(error)
            } else if let value = value {
                do {
                    let jsonString = try self.encodeJson(value)
                    call.resolve(["demographic": jsonString])
                } catch let encodingError {
                    print(encodingError)
                    call.reject(encodingError.localizedDescription)
                }
            } else {
                // No demographic stored for this profile: resolve with an object that has no
                // `demographic`, the same as the Android bridge.
                call.resolve([:])
            }
        }
    }

    @objc func postDemographic(_ call: CAPPluginCall) {
        guard let demographic = call.getObject("demographic") else {
            call.reject("Sahha postDemographic demographic parameter is missing")
            return
        }

        var sahhaDemographic = SahhaDemographic()
        

        if let gender = demographic["gender"] as? String {
            sahhaDemographic.gender = gender
        }

        if let birthDate = demographic["birthDate"] as? String {
            sahhaDemographic.birthDate = birthDate
        }

        Sahha.postDemographic(sahhaDemographic) { error, success in
            if let error = error {
                call.reject(error)
            } else {
                call.resolve(["success": success])
            }
        }
    }

    private func parseSensors(from call: CAPPluginCall, methodName: String) -> Set<SahhaSensor>? {
        guard let sensors = call.getArray("sensors") as? [String] else {
            call.reject("Sahha \(methodName) sensors parameter is missing")
            return nil
        }

        var configSensors = Set<SahhaSensor>()
        for sensor in sensors {
            guard let configSensor = SahhaSensor(rawValue: sensor) else {
                call.reject("Sahha sensor parameter is not valid")
                return nil
            }
            configSensors.insert(configSensor)
        }

        return configSensors
    }

    /// Maps a sensor status to the TS SahhaSensorStatus enum ordinal: 0..3
    private static func statusOrdinal(_ sensorStatus: SahhaSensorStatus) -> Int {
        switch sensorStatus {
        case .pending: return 0
        case .unavailable: return 1
        case .disabled: return 2
        case .enabled: return 3
        // The SDK reports .indeterminate externally as enabled (see
        // HealthKitManager.getSensorStatus); mirror that if it ever surfaces here.
        case .indeterminate: return 3
        @unknown default: return 0
        }
    }

    @objc func getSensorStatus(_ call: CAPPluginCall) {
        guard let configSensors = parseSensors(from: call, methodName: "getSensorStatus") else {
            return
        }

        Sahha.getSensorStatus(configSensors) { error, sensorStatus in
            if let error = error {
                call.reject(error)
            } else {
                call.resolve(["status": Self.statusOrdinal(sensorStatus)])
            }
        }
    }

    @objc func enableSensors(_ call: CAPPluginCall) {
        guard let configSensors = parseSensors(from: call, methodName: "enableSensors") else {
            return
        }

        // The native SDK resolves the resulting sensor status in the callback,
        // so no second getSensorStatus round trip is needed.
        Sahha.enableSensors(configSensors) { error, sensorStatus in
            if let error = error {
                call.reject(error)
            } else {
                call.resolve(["status": Self.statusOrdinal(sensorStatus)])
            }
        }
    }

    @objc func getScores(_ call: CAPPluginCall) {
        guard let types = call.getArray("types", String.self) else {
            call.reject("Sahha getScores types parameter is missing")
            return
        }

        guard let startDateEpochMilli = call.getDouble("startDateTime") else {
            call.reject("Sahha getScores startDateTime parameter is missing")
            return
        }

        guard let endDateEpochMilli = call.getDouble("endDateTime") else {
            call.reject("Sahha getScores endDateTime parameter is missing")
            return
        }

        var sahhaScoreTypes = Set<SahhaScoreType>()
        for type in types {
            if let scoreType = SahhaScoreType(rawValue: type) {
                sahhaScoreTypes.insert(scoreType)
            } else {
                call.reject("Sahha score type parameter is invalid")
                return
            }
        }

        let startDate = Date(timeIntervalSince1970: startDateEpochMilli / 1000)
        let endDate = Date(timeIntervalSince1970: endDateEpochMilli / 1000)

        Sahha.getScores(types: sahhaScoreTypes, startDateTime: startDate, endDateTime: endDate) {
            error, scores in
            if let error = error {
                call.reject(error)
            } else if let scores = scores {
                do {
                    let jsonString = try self.encodeJson(scores)
                    call.resolve(["value": jsonString])
                } catch let encodingError {
                    print(encodingError)
                    Sahha.postError(
                        framework: .capacitor,
                        message: encodingError.localizedDescription,
                        path: "SahhaCapacitor", method: "getScores",
                        body: "jsonEncoder")
                    call.reject(encodingError.localizedDescription)
                }
            } else {
                call.reject("No scores found")
            }
        }
    }

    @objc func getBiomarkers(_ call: CAPPluginCall) {
        guard let categories = call.getArray("categories", String.self) else {
            call.reject("Sahha getBiomarkers categories parameter is missing")
            return
        }

        guard let types = call.getArray("types", String.self) else {
            call.reject("Sahha getBiomarkers types parameter is missing")
            return
        }

        guard let startDateEpochMilli = call.getDouble("startDateTime") else {
            call.reject("Sahha getBiomarkers startDateTime parameter is missing")
            return
        }

        guard let endDateEpochMilli = call.getDouble("endDateTime") else {
            call.reject("Sahha getBiomarkers endDateTime parameter is missing")
            return
        }

        var sahhaBiomarkerCategories = Set<SahhaBiomarkerCategory>()
        for category in categories {
            if let biomarkerCategory = SahhaBiomarkerCategory(rawValue: category) {
                sahhaBiomarkerCategories.insert(biomarkerCategory)
            } else {
                call.reject("Sahha biomarker category parameter is invalid")
                return
            }
        }

        var sahhaBiomarkerTypes = Set<SahhaBiomarkerType>()
        for type in types {
            if let biomarkerType = SahhaBiomarkerType(rawValue: type) {
                sahhaBiomarkerTypes.insert(biomarkerType)
            } else {
                call.reject("Sahha biomarker type parameter is invalid")
                return
            }
        }

        let startDate = Date(timeIntervalSince1970: startDateEpochMilli / 1000)
        let endDate = Date(timeIntervalSince1970: endDateEpochMilli / 1000)

        Sahha.getBiomarkers(
            categories: sahhaBiomarkerCategories, types: sahhaBiomarkerTypes,
            startDateTime: startDate, endDateTime: endDate
        ) { error, biomarkers in
            if let error = error {
                call.reject(error)
            } else if let biomarkers = biomarkers {
                do {
                    let jsonString = try self.encodeJson(biomarkers)
                    call.resolve(["value": jsonString])
                } catch let encodingError {
                    print(encodingError)
                    Sahha.postError(
                        framework: .capacitor,
                        message: encodingError.localizedDescription,
                        path: "SahhaCapacitor", method: "getBiomarkers",
                        body: "jsonEncoder")
                    call.reject(encodingError.localizedDescription)
                }
            } else {
                call.reject("No biomarkers found")
            }
        }
    }

    @objc func getStats(_ call: CAPPluginCall) {
        guard let sensor = call.getString("sensor") else {
            call.reject("Sahha getStats sensor parameter is missing")
            return
        }

        guard let startDateEpochMilli = call.getDouble("startDateTime") else {
            call.reject("Sahha getStats startDateTime parameter is missing")
            return
        }

        guard let endDateEpochMilli = call.getDouble("endDateTime") else {
            call.reject("Sahha getStats endDateTime parameter is missing")
            return
        }

        let startDate = Date(timeIntervalSince1970: startDateEpochMilli / 1000)
        let endDate = Date(timeIntervalSince1970: endDateEpochMilli / 1000)

        if let sahhaSensor = SahhaSensor(rawValue: sensor) {
            Sahha.getStats(sensor: sahhaSensor, startDateTime: startDate, endDateTime: endDate) {
                error, stats in
                if let error = error {
                    if error.lowercased().contains("found") {
                        call.resolve(["value": "[]"])
                    } else {
                        call.reject(error)
                    }
                } else {
                    do {
                        let jsonEncoder = JSONEncoder()
                        jsonEncoder.outputFormatting = .prettyPrinted
                        let jsonData = try jsonEncoder.encode(stats)
                        if let string = String(data: jsonData, encoding: .utf8) {
                            call.resolve(["value": string])
                        } else {
                            call.reject("Encoding error")
                        }
                    } catch let encodingError {
                        print(encodingError)
                        Sahha.postError(
                            framework: .capacitor,
                            message: encodingError.localizedDescription,
                            path: "SahhaCapacitor", method: "getStats",
                            body: "jsonEncoder")
                        call.reject(encodingError.localizedDescription)
                        return
                    }
                }
            }
        } else {
            call.reject("Invalid sensor: \(sensor)")
        }
    }

    @objc func getSamples(_ call: CAPPluginCall) {
        guard let sensor = call.getString("sensor") else {
            call.reject("Sahha getSamples sensor parameter is missing")
            return
        }

        guard let startDateEpochMilli = call.getDouble("startDateTime") else {
            call.reject("Sahha getSamples startDate parameter is missing")
            return
        }

        guard let endDateEpochMilli = call.getDouble("endDateTime") else {
            call.reject("Sahha getSamples endDate parameter is missing")
            return
        }

        let startDate = Date(timeIntervalSince1970: startDateEpochMilli / 1000)
        let endDate = Date(timeIntervalSince1970: endDateEpochMilli / 1000)

        if let sahhaSensor = SahhaSensor(rawValue: sensor) {
            Sahha.getSamples(sensor: sahhaSensor, startDateTime: startDate, endDateTime: endDate) {
                error, stats in
                if let error = error {
                    if error.lowercased().contains("found") {
                        call.resolve(["value": "[]"])
                    } else {
                        call.reject(error)
                    }
                } else {
                    do {
                        let jsonEncoder = JSONEncoder()
                        jsonEncoder.outputFormatting = .prettyPrinted
                        let jsonData = try jsonEncoder.encode(stats)
                        if let string = String(data: jsonData, encoding: .utf8) {
                            call.resolve(["value": string])
                        } else {
                            call.reject("Encoding error")
                        }
                    } catch let encodingError {
                        print(encodingError)
                        Sahha.postError(
                            framework: .capacitor,
                            message: encodingError.localizedDescription,
                            path: "SahhaCapacitor", method: "getSamples",
                            body: "jsonEncoder")
                        call.reject(encodingError.localizedDescription)
                        return
                    }
                }
            }
        } else {
            call.reject("Invalid sensor: \(sensor)")
        }
    }

    @objc func postSensorData(_ call: CAPPluginCall) {
        Sahha.postSensorData { _ in
            call.resolve()
        }
    }

    @objc func openAppSettings(_ call: CAPPluginCall) {
        Sahha.openAppSettings()
        call.resolve()
    }
}
