import Foundation

enum TransitTripFixture {
    static func leg(hour: Int = 11, delay: Int = 0, from: (id: Int, minute: Int) = (20036308, 28),
                    to: (id: Int, minute: Int) = (20016032, 45), walk: Bool = false) -> String {
        let mode = walk ? "type=\"99\"" : "type=\"6\" motType=\"13\""
        let distance = walk ? "distance=\"155\"" : ""
        return """
        <itdPartialRoute type="PT" active="1" timeMinute="\(to.minute - from.minute)" bookingCode="S0" partialRouteType="normal"
                         bufBef="-1" bufAft="-1" \(distance)>
          \(point(hour: hour, minute: from.minute, delay: delay, usage: "departure", stop: from.id))
          \(point(hour: hour, minute: to.minute, delay: delay, usage: "arrival", stop: to.id))
          <itdMeansOfTransport name="RB 31" shortname="RB 31" symbol="RB31" \(mode) destination="Duisburg Hbf"
                               network="ddb" TTB="0" STT="0" ROP="0" stateless="ddb:90E31" tC="1" lineDisplay="line">
            <motDivaParams line="90E31" project="j27" direction="R" supplement=" " network="ddb"/>
          </itdMeansOfTransport>
        </itdPartialRoute>
        """
    }

    private static func point(hour: Int, minute: Int, delay: Int, usage: String, stop: Int) -> String {
        """
        <itdPoint stopID="\(stop)" usage="\(usage)" area="0" name="Stop" nameWO="Stop" place="Moers" platformName="1"
                  x="6.64" y="51.45" mapName="WGS84" omc="1" placeID="1">
          <itdDateTime><itdDate year="2026" month="12" day="31" weekday="5"/><itdTime hour="\(hour)" minute="\(minute + delay)"/></itdDateTime>
          <itdDateTimeTarget><itdDate year="2026" month="12" day="31" weekday="5"/><itdTime hour="\(hour)" minute="\(minute)"/></itdDateTimeTarget>
        </itdPoint>
        """
    }
}
