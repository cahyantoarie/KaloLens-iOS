import Foundation
import UIKit
import Vision
import CoreML

struct VisionAnalysisResult {
    let predictions: [FoodPrediction]
    let usedCloudBYOK: Bool
    let lowConfidenceWarning: Bool
    let cloudCustomNote: String?
}

/// Stateless, zero-storage food image analyzer.
/// Processes UIImage strictly in RAM (resized <= 512px) and releases immediately.
final class FoodVisionAnalyzer {
    private var cachedCoreMLModel: VNCoreMLModel?

    init() {
        // Automatically loads compiled Core ML model if bundled inside .ipa (FoodClassifier.mlmodelc)
        if let modelURL = Bundle.main.url(forResource: "FoodClassifier", withExtension: "mlmodelc"),
           let mlModel = try? MLModel(contentsOf: modelURL),
           let vnModel = try? VNCoreMLModel(for: mlModel) {
            self.cachedCoreMLModel = vnModel
        }
    }

    func analyze(
        image: UIImage,
        catalog: [FoodItem],
        byokEndpoint: URL? = nil,
        byokAPIKey: String? = nil
    ) async -> VisionAnalysisResult {
        let resized = resizeForInference(image, maxDimension: 512)

        // Optional Mode 2: Stateless BYOK Vision AI (zero backend, zero disk cache)
        if let endpoint = byokEndpoint, let apiKey = byokAPIKey, !apiKey.trimmingCharacters(in: .whitespaces).isEmpty {
            if let cloudResult = await analyzeWithStatelessBYOK(image: resized, catalog: catalog, endpoint: endpoint, apiKey: apiKey) {
                return cloudResult
            }
        }

        // Mode 1 (Primary): 100% Offline On-Device Core ML / Vision Framework
        if let vnModel = cachedCoreMLModel {
            let mlPredictions = await runCoreML(image: resized, model: vnModel, catalog: catalog)
            if !mlPredictions.isEmpty {
                let topConf = mlPredictions.first?.confidence ?? 0
                return VisionAnalysisResult(
                    predictions: mlPredictions,
                    usedCloudBYOK: false,
                    lowConfidenceWarning: topConf < 0.40,
                    cloudCustomNote: nil
                )
            }
        }

        // Built-in Apple Vision VNClassifyImageRequest (iOS 16+ Neural Engine, 100% offline, zero extra binary weight)
        let visionPredictions = await runBuiltInAppleVision(image: resized, catalog: catalog)
        let topConf = visionPredictions.first?.confidence ?? 0
        return VisionAnalysisResult(
            predictions: visionPredictions,
            usedCloudBYOK: false,
            lowConfidenceWarning: topConf < 0.40,
            cloudCustomNote: nil
        )
    }

    private func runCoreML(image: UIImage, model: VNCoreMLModel, catalog: [FoodItem]) async -> [FoodPrediction] {
        guard let cgImage = image.cgImage else { return [] }
        return await withCheckedContinuation { continuation in
            let request = VNCoreMLRequest(model: model) { req, _ in
                guard let observations = req.results as? [VNClassificationObservation] else {
                    continuation.resume(returning: [])
                    return
                }
                let matched = self.mapObservations(observations, catalog: catalog)
                continuation.resume(returning: matched)
            }
            request.imageCropAndScaleOption = .centerCrop
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: [])
            }
        }
    }

    private func runBuiltInAppleVision(image: UIImage, catalog: [FoodItem]) async -> [FoodPrediction] {
        guard let cgImage = image.cgImage else { return fallbackTop3(catalog: catalog) }
        return await withCheckedContinuation { continuation in
            let request = VNClassifyImageRequest { req, _ in
                guard let observations = req.results as? [VNClassificationObservation] else {
                    continuation.resume(returning: self.fallbackTop3(catalog: catalog))
                    return
                }
                let matched = self.mapObservations(observations, catalog: catalog)
                if matched.isEmpty {
                    continuation.resume(returning: self.fallbackTop3(catalog: catalog))
                } else {
                    continuation.resume(returning: matched)
                }
            }
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: self.fallbackTop3(catalog: catalog))
            }
        }
    }

    private func mapObservations(_ observations: [VNClassificationObservation], catalog: [FoodItem]) -> [FoodPrediction] {
        var scores: [String: (FoodItem, Double)] = [:]
        for obs in observations.prefix(15) {
            let token = obs.identifier.lowercased().replacingOccurrences(of: " ", with: "_")
            let conf = Double(obs.confidence)
            for item in catalog {
                let isMatch = item.mlLabels.contains { label in
                    let norm = label.lowercased()
                    return token.contains(norm) || norm.contains(token)
                }
                if isMatch {
                    let existing = scores[item.id]?.1 ?? 0
                    if conf > existing {
                        scores[item.id] = (item, conf)
                    }
                }
            }
        }
        let sorted = scores.values
            .sorted { $0.1 > $1.1 }
            .prefix(3)
            .map { FoodPrediction(food: $0.0, confidence: $0.1) }
        return Array(sorted)
    }

    private func fallbackTop3(catalog: [FoodItem]) -> [FoodPrediction] {
        let preferredIDs = ["ayam_bakar_dada", "nasi_goreng_ayam", "gado_gado"]
        var picks: [FoodPrediction] = []
        for (idx, id) in preferredIDs.enumerated() {
            if let item = catalog.first(where: { $0.id == id }) {
                picks.append(FoodPrediction(food: item, confidence: max(0.25, 0.36 - Double(idx) * 0.05)))
            }
        }
        if picks.isEmpty {
            return catalog.prefix(3).map { FoodPrediction(food: $0, confidence: 0.30) }
        }
        return picks
    }

    /// Optional Stateless Vision AI (BYOK): sends ephemeral compressed JPEG directly, zero storage/cache.
    private func analyzeWithStatelessBYOK(
        image: UIImage,
        catalog: [FoodItem],
        endpoint: URL,
        apiKey: String
    ) async -> VisionAnalysisResult? {
        guard let jpegData = image.jpegData(compressionQuality: 0.72) else { return nil }
        let base64 = jpegData.base64EncodedString()
        let allowedIDs = catalog.map(\.id).prefix(60).joined(separator: ", ")

        let payload: [String: Any] = [
            "model": "gpt-4o-mini",
            "response_format": ["type": "json_object"],
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": "Identify the primary food in this photo. Return JSON with keys: matched_id (closest from: \(allowedIDs)), confidence (0.0-1.0), note_id (short Indonesian nutrition tip)."
                        ],
                        [
                            "type": "image_url",
                            "image_url": ["url": "data:image/jpeg;base64,\(base64)"]
                        ]
                    ]
                ]
            ]
        ]

        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = body
        req.timeoutInterval = 15

        // Ephemeral session: zero URLCache, zero cookies, zero disk writes
        let session = URLSession(configuration: .ephemeral)
        guard let (data, response) = try? await session.data(for: req),
              let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String,
              let contentData = content.data(using: .utf8),
              let parsed = try? JSONSerialization.jsonObject(with: contentData) as? [String: Any],
              let matchedID = parsed["matched_id"] as? String,
              let item = catalog.first(where: { $0.id == matchedID }) else {
            return nil
        }

        let conf = parsed["confidence"] as? Double ?? 0.85
        let note = parsed["note_id"] as? String
        var predictions = [FoodPrediction(food: item, confidence: conf)]
        for alt in catalog.filter({ $0.category == item.category && $0.id != item.id }).prefix(2) {
            predictions.append(FoodPrediction(food: alt, confidence: max(0.2, conf - 0.25)))
        }
        return VisionAnalysisResult(
            predictions: predictions,
            usedCloudBYOK: true,
            lowConfidenceWarning: conf < 0.40,
            cloudCustomNote: note
        )
    }

    private func resizeForInference(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return image }
        let ratio = maxDimension / maxSide
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
