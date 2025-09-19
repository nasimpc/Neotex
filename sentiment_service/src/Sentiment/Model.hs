module Sentiment.Model ( Model(..)
                        , initModel
                        , forwardMLP
                        , trainModel
                        , predict
                        , batches
                        ) where

import Torch
import Sentiment.API
import Sentiment.Data
import Data.Text (Text)
import Control.Monad (foldM)
import qualified Data.List as L
import Data.List (partition)
import System.Random (mkStdGen, randoms)

data Model = MLP Linear Linear Linear
  deriving (Show)

initModel :: IO Model
initModel = do
  l1 <- sample (LinearSpec vocabSize 1024)
  l2 <- sample (LinearSpec 1024 256)
  l3 <- sample (LinearSpec 256 2)   -- exactly 2 classes
  pure (MLP l1 l2 l3)

forwardMLP :: Model -> Tensor -> Tensor
forwardMLP (MLP l1 l2 l3) x0 =
  let x = if (shape x0) == [vocabSize] then unsqueeze (Dim 0) x0 else x0
      h1 = relu (linear l1 x)
      h2 = relu (linear l2 h1)
  in linear l3 h2  -- logits

-- Cross-entropy over a batch using NLL loss on log-softmaxed logits.
crossEntropyBatch :: Tensor -> Tensor -> Tensor
crossEntropyBatch logits targets =
  let sh = shape logits
      numClasses = case sh of
        (_:n:_) -> n
        _       -> error ("crossEntropyBatch: unexpected logits shape " ++ show sh)
      logProbs = logSoftmax (Dim 1) logits
      ys0 :: [Int]
      ys0 = (asValue (toType Int64 targets) :: [Int])
      ys  = map (\y -> if y < 0 then 0 else if y >= numClasses then numClasses - 1 else y) ys0
      -- one-hot rows
      ohRow y = [ if i == y then (1.0 :: Float) else 0.0 | i <- [0..numClasses-1] ]
      oneHot = asTensor (map ohRow ys) :: Tensor              -- [B, C]
      pickedLog = sumDim (Dim 1) KeepDim Float (oneHot * logProbs)  -- [B, 1]
      meanLossT = negate (meanDim (Dim 0) RemoveDim Float pickedLog) -- [1] -> scalar with RemoveDim
  in meanLossT



updateLinear :: Double -> Linear -> [Tensor] -> IO Linear
updateLinear lr (Linear w b) [gw, gb] = do
  let w' = toDependent w - (asTensor (realToFrac lr :: Float)) * gw
      b' = toDependent b - (asTensor (realToFrac lr :: Float)) * gb
  wI <- makeIndependent w'
  bI <- makeIndependent b'
  pure (Linear wI bI)
updateLinear _ _ _ = error "updateLinear: unexpected gradient structure"

sgdBatch :: Double -> Model -> (Tensor, Tensor) -> IO Model
sgdBatch lr (MLP l1 l2 l3) (xb, yb) = do
  -- DEBUG: print label range for this batch
  let ysDbg :: [Int]
      ysDbg = (asValue (toType Int64 yb) :: [Int])
  putStrLn ("TRAIN train batch labels min/max: " ++ show (minimum ysDbg, maximum ysDbg))
  let logits = forwardMLP (MLP l1 l2 l3) xb
      sh = shape logits
      numClassesDbg = case sh of { (_:n:_) -> n; _ -> -1 }
  putStrLn ("TRAIN loss numClasses: " ++ show numClassesDbg)
  let loss   = crossEntropyBatch logits yb
      params = flattenParameters l1 ++ flattenParameters l2 ++ flattenParameters l3
      grads  = grad loss params
      [gw1, gb1, gw2, gb2, gw3, gb3] = grads
  l1' <- updateLinear lr l1 [gw1, gb1]
  l2' <- updateLinear lr l2 [gw2, gb2]
  l3' <- updateLinear lr l3 [gw3, gb3]
  pure (MLP l1' l2' l3')



-- Build mini-batches from (feature, labelInt). Clamp labels to [0,1].
batches :: Int -> [(Tensor, Int)] -> [(Tensor, Tensor)]
batches n xs
  | null xs   = []
  | otherwise =
      let (a,b) = splitAt n xs
          xb = cat (Dim 0) [ if shape x == [vocabSize] then unsqueeze (Dim 0) x else x | (x,_) <- a ]
          clamp01 y = if y <= 0 then 0 else 1
          ys = map (\(_,y) -> clamp01 y) a :: [Int]
          yb = asTensor ys :: Tensor
      in (xb, yb) : batches n b

trainModel :: Model -> [(Tensor, Int)] -> IO Model


-- Build stratified mini-batches from shuffled dataset
batchesStratified :: Int -> [(Tensor, Int)] -> [(Tensor, Tensor)]
batchesStratified bs ds =
  let (pos, neg) = partition ((==1) . snd) ds
      go p n
        | null p || null n = []
        | otherwise =
            let wantP = bs `Prelude.div` 2
                wantN = bs - wantP
                (pTake, pRest) = splitAt wantP p
                (nTake, nRest) = splitAt wantN n
                a = pTake ++ nTake
                xb = cat (Dim 0) [ if shape x == [vocabSize] then unsqueeze (Dim 0) x else x | (x,_) <- a ]
                ys = map snd a :: [Int]
                yb = asTensor ys :: Tensor
            in (xb, yb) : go pRest nRest
  in go pos neg

trainModel m0 dataset = do
  let epochs = 20
      lr     = 0.05
      bs     = 64
  foldM (\m e -> do
           let seed = 1234 + e
               rs   = Prelude.take (length dataset) (randoms (mkStdGen seed) :: [Int])
               dsShuffled = map fst $ L.sortOn snd (zip dataset rs)
               dsB  = batchesStratified bs dsShuffled
           m' <- foldM (sgdBatch lr) m dsB
           let (xbLast, _) = last dsB
               logitsLast = forwardMLP m' xbLast
               meanLogits = meanDim (Dim 0) RemoveDim Float logitsLast
           putStrLn ("TRAIN epoch logits mean: " ++ show (asValue meanLogits :: [Float]))
           pure m'
        ) m0 [1..epochs]


predict :: Model -> [Text] -> [Text] -> Sentiment
predict m vocab tokens =
  let vec = vectorize vocab tokens
      logits = forwardMLP m vec
      (_, idx) = maxDim (Dim 1) RemoveDim logits
      cls = (asValue (squeezeAll idx) :: Int)
  in if cls == 1 then Positive else Negative
