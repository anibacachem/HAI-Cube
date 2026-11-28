import Vision
import CoreImage
import UIKit

/// Rasgos que se sacan de la foto.
struct SubjectTraits {
    /// Color promedio del sujeto.
    let color: UIColor
    /// Ancho dividido por alto del sujeto. Más de 1 = más largo que alto; menos de 1 = más alto que largo.
    let aspect: Double
}

/// Extrae rasgos del sujeto de una foto, todo en el dispositivo.
enum SubjectAnalyzer {
    enum AnalyzerError: Error { case noSubject }

    /// Segmenta el sujeto principal (Vision) y devuelve su color promedio y su proporción ancho/alto.
    static func analyze(_ image: UIImage) throws -> SubjectTraits {
        guard let cg = image.cgImage else { throw AnalyzerError.noSubject }
        let handler = VNImageRequestHandler(cgImage: cg, orientation: CGImagePropertyOrientation(image.imageOrientation))
        let request = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([request])
        guard let obs = request.results?.first, !obs.allInstances.isEmpty else { throw AnalyzerError.noSubject }
        let maskBuffer = try obs.generateScaledMaskForImage(forInstances: obs.allInstances, from: handler)

        let n = 64
        let ctx = CIContext()
        let source = CIImage(cgImage: cg).oriented(CGImagePropertyOrientation(image.imageOrientation))
        let mask = CIImage(cvPixelBuffer: maskBuffer)

        func pixels(_ ci: CIImage, gray: Bool) -> [UInt8] {
            let scaled = ci.transformed(by: CGAffineTransform(scaleX: CGFloat(n) / ci.extent.width,
                                                              y: CGFloat(n) / ci.extent.height))
            var buf = [UInt8](repeating: 0, count: n * n * 4)
            ctx.render(scaled, toBitmap: &buf, rowBytes: n * 4, bounds: CGRect(x: 0, y: 0, width: n, height: n),
                       format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
            return buf
        }

        let img = pixels(source, gray: false)
        let msk = pixels(mask, gray: true)
        var r = 0.0, g = 0.0, b = 0.0, w = 0.0
        // Caja que rodea al sujeto en la cuadrícula de 64×64
        var minX = n, maxX = -1, minY = n, maxY = -1
        for i in 0..<(n * n) {
            let m = Double(msk[i * 4]) / 255
            guard m > 0.5 else { continue }
            r += Double(img[i * 4]); g += Double(img[i * 4 + 1]); b += Double(img[i * 4 + 2]); w += 1
            let x = i % n, y = i / n
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        }
        guard w > 0 else { throw AnalyzerError.noSubject }
        let color = UIColor(red: r / w / 255, green: g / w / 255, blue: b / w / 255, alpha: 1)

        // La cuadrícula aplasta la foto a un cuadrado: se corrige con el tamaño real de la foto.
        let boxW = Double(maxX - minX + 1) / Double(n) * Double(source.extent.width)
        let boxH = Double(maxY - minY + 1) / Double(n) * Double(source.extent.height)
        return SubjectTraits(color: color, aspect: boxW / boxH)
    }
}

extension CGImagePropertyOrientation {
    init(_ o: UIImage.Orientation) {
        switch o {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
