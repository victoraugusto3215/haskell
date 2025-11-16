{-# LANGUAGE OverloadedStrings #-}

-- missing imports and language extensions
import Web.Scotty
import Data.Aeson (FromJSON, object, (.=))
import GHC.Generics (Generic)
import Data.Text.Lazy (pack)
import Network.Wai.Middleware.RequestLogger (logStdoutDev)
import Network.HTTP.Types.Status (badRequest400)
import System.Environment (lookupEnv)

data CompoundReq = CompoundReq
  { principal    :: Double
  , rate         :: Double
  , timesPerYear :: Int
  , years        :: Double
  } deriving (Show, Generic)

instance FromJSON CompoundReq

main :: IO ()
main = do
  mAllowed <- lookupEnv "FRONTEND_ORIGIN"
  let allowedOrigin = maybe "*" id mAllowed
  print ("Starting backend. FRONTEND_ORIGIN = " ++ show allowedOrigin)
  scotty 8080 $ do
    middleware logStdoutDev

    options "/api/compound" $ do
      setHeader "Access-Control-Allow-Origin" (pack allowedOrigin)
      setHeader "Access-Control-Allow-Methods" "POST, OPTIONS"
      setHeader "Access-Control-Allow-Headers" "Content-Type"
      text ""

    post "/api/compound" $ do
      setHeader "Access-Control-Allow-Origin" (pack allowedOrigin)
      setHeader "Content-Type" "application/json"
      req <- (jsonData :: ActionM CompoundReq) `rescue` (\_ -> do
                status badRequest400
                json $ object ["error" .= ("invalid or missing JSON body" :: String)]
                finish)

      let p = principal req
          r = rate req
          n = timesPerYear req
          t = years req

      if invalidInput p r n t
        then do
          status badRequest400
          json $ object ["error" .= ("validation failed: ensure principal>0, rate>=0, years>0, timesPerYear>=1" :: String)]
        else do
          let base = 1 + r / fromIntegral n
              exponent = fromIntegral n * t
              a = p * (base ** exponent)
              rounded = (fromIntegral (round (a * 100))) / 100 :: Double
          json $ object
            [ "amount" .= rounded
            , "principal" .= p
            , "rate" .= r
            , "timesPerYear" .= n
            , "years" .= t
            ]

invalidInput :: Double -> Double -> Int -> Double -> Bool
invalidInput p r n t = any bad [p, r, t] || n < 1
  where bad x = isNaN x || isInfinite x || x < 0
